import Foundation
import UIKit

/// Manages user sessions and tracks session-level metrics
final class SessionManager {
    
    // MARK: - Singleton
    
    static let shared = SessionManager()
    private init() {
        setupNotifications()
        startNewSession()
    }
    
    // MARK: - Properties
    
    /// Current session ID
    private(set) var sessionId: String = UUID().uuidString
    
    /// When the current session started
    private(set) var sessionStartTime: Date = Date()
    
    /// Number of events tracked in this session
    private(set) var eventCount: Int = 0
    
    /// Number of screens viewed in this session
    private(set) var screenCount: Int = 0
    
    /// Session timeout (30 minutes of inactivity)
    private let sessionTimeout: TimeInterval = 30 * 60
    
    /// Last activity timestamp
    private var lastActivityTime: Date = Date()
    
    /// Background entry time
    private var backgroundEntryTime: Date?
    
    // MARK: - Public Methods
    
    /// Record an event (increments counter)
    func recordEvent() {
        eventCount += 1
        lastActivityTime = Date()
    }
    
    /// Record a screen view
    func recordScreenView() {
        screenCount += 1
        lastActivityTime = Date()
    }
    
    /// Session duration in seconds
    var sessionDuration: TimeInterval {
        Date().timeIntervalSince(sessionStartTime)
    }
    
    /// Check if session is still valid
    var isSessionValid: Bool {
        Date().timeIntervalSince(lastActivityTime) < sessionTimeout
    }
    
    // MARK: - Private Methods
    
    private func startNewSession() {
        sessionId = UUID().uuidString
        sessionStartTime = Date()
        eventCount = 0
        screenCount = 0
        lastActivityTime = Date()
        
        KrevlLogger.debug("New session started: \(sessionId)")
    }
    
    private func setupNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillEnterForeground),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
    }
    
    @objc private func appDidEnterBackground() {
        backgroundEntryTime = Date()
    }
    
    @objc private func appWillEnterForeground() {
        guard let backgroundTime = backgroundEntryTime else { return }
        
        let timeInBackground = Date().timeIntervalSince(backgroundTime)
        
        // Start new session if background time exceeds timeout
        if timeInBackground > sessionTimeout {
            startNewSession()
        }
        
        backgroundEntryTime = nil
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

