import Foundation
import UIKit

/// Queues events and sends them in batches to the server
final class EventQueue {
    
    // MARK: - Properties
    
    private var events: [KrevlEvent] = []
    private let queue = DispatchQueue(label: "com.krevl.eventqueue", qos: .utility)
    private var flushTimer: Timer?
    private var apiClient: APIClient?
    
    /// Maximum events to batch before sending
    private let maxBatchSize = 20
    
    /// Interval between automatic flushes (30 seconds)
    private let flushInterval: TimeInterval = 30
    
    /// Key for persisting events
    private let persistenceKey = "krevl_pending_events"
    
    // MARK: - Lifecycle
    
    func start(apiClient: APIClient) {
        self.apiClient = apiClient
        
        // Load any persisted events from previous session
        loadPersistedEvents()
        
        // Setup flush timer
        setupFlushTimer()
        
        // Setup app lifecycle observers
        setupNotifications()
        
        KrevlLogger.debug("EventQueue started")
    }
    
    func stop() {
        flushTimer?.invalidate()
        flushTimer = nil
        
        // Persist any remaining events
        persistEvents()
        
        KrevlLogger.debug("EventQueue stopped")
    }
    
    // MARK: - Public Methods
    
    /// Add an event to the queue
    func enqueue(_ event: KrevlEvent) {
        queue.async { [weak self] in
            guard let self = self else { return }
            
            self.events.append(event)
            SessionManager.shared.recordEvent()
            
            KrevlLogger.debug("Event queued: \(event.eventType) (queue size: \(self.events.count))")
            
            // Flush if we've reached max batch size
            if self.events.count >= self.maxBatchSize {
                self.flush()
            }
        }
    }
    
    /// Manually flush all events
    func flush() {
        queue.async { [weak self] in
            self?.sendPendingEvents()
        }
    }
    
    // MARK: - Private Methods
    
    private func setupFlushTimer() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            self.flushTimer?.invalidate()
            self.flushTimer = Timer.scheduledTimer(withTimeInterval: self.flushInterval, repeats: true) { [weak self] _ in
                self?.flush()
            }
        }
    }
    
    private func setupNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillResignActive),
            name: UIApplication.willResignActiveNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidBecomeActive),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillTerminate),
            name: UIApplication.willTerminateNotification,
            object: nil
        )
    }
    
    @objc private func appWillResignActive() {
        // Flush and persist when app goes to background
        flush()
        queue.async { [weak self] in
            self?.persistEvents()
        }
    }
    
    @objc private func appDidBecomeActive() {
        // Resume flush timer
        setupFlushTimer()
    }
    
    @objc private func appWillTerminate() {
        // Persist any remaining events
        queue.sync { [weak self] in
            self?.persistEvents()
        }
    }
    
    private func sendPendingEvents() {
        guard !events.isEmpty else { return }
        guard let apiClient = apiClient else {
            KrevlLogger.warning("APIClient not configured, events will be persisted")
            persistEvents()
            return
        }
        
        let eventsToSend = events
        events.removeAll()
        
        Task {
            do {
                try await apiClient.sendEvents(eventsToSend)
                KrevlLogger.debug("Successfully sent \(eventsToSend.count) events")
            } catch {
                KrevlLogger.error("Failed to send events", error: error)
                
                // Re-queue failed events
                self.queue.async { [weak self] in
                    self?.events.insert(contentsOf: eventsToSend, at: 0)
                    self?.persistEvents()
                }
            }
        }
    }
    
    // MARK: - Persistence
    
    private func persistEvents() {
        guard !events.isEmpty else {
            UserDefaults.standard.removeObject(forKey: persistenceKey)
            return
        }
        
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(events)
            UserDefaults.standard.set(data, forKey: persistenceKey)
            KrevlLogger.debug("Persisted \(events.count) events")
        } catch {
            KrevlLogger.error("Failed to persist events", error: error)
        }
    }
    
    private func loadPersistedEvents() {
        guard let data = UserDefaults.standard.data(forKey: persistenceKey) else { return }
        
        do {
            let decoder = JSONDecoder()
            let persistedEvents = try decoder.decode([KrevlEvent].self, from: data)
            events.insert(contentsOf: persistedEvents, at: 0)
            UserDefaults.standard.removeObject(forKey: persistenceKey)
            KrevlLogger.debug("Loaded \(persistedEvents.count) persisted events")
        } catch {
            KrevlLogger.error("Failed to load persisted events", error: error)
            UserDefaults.standard.removeObject(forKey: persistenceKey)
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        flushTimer?.invalidate()
    }
}

