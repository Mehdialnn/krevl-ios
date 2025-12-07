import Foundation
import UIKit

/// Protocol for receiving frustration detection events
protocol FrustrationDetectorDelegate: AnyObject {
    func frustrationDetected(level: FrustrationLevel, signals: [FrustrationSignal], context: String?)
}

/// Detects user frustration through various signals
final class FrustrationDetector {
    
    // MARK: - Properties
    
    weak var delegate: FrustrationDetectorDelegate?
    var currentScreen: String?
    
    private var recentTaps: [Date] = []
    private var recentFailures: [Date] = []
    private var satisfactionEvents: [(level: SatisfactionLevel, date: Date)] = []
    private var lastInterventionTime: Date?
    private var tapGestureRecognizer: UIGestureRecognizer?
    
    /// Time window for rage tap detection (seconds)
    private let tapWindow: TimeInterval = 2.0
    
    /// Number of taps required in window to trigger rage tap
    private let rageTapThreshold = 6
    
    /// Time window for failure detection (seconds)
    private let failureWindow: TimeInterval = 30
    
    /// Number of failures required in window to trigger
    private let failureThreshold = 3
    
    /// Cooldown between interventions (seconds)
    private let interventionCooldown: TimeInterval = 60
    
    // MARK: - Computed Properties
    
    /// Calculate satisfaction score from recent events (0-1)
    var satisfactionScore: Double {
        let recent = satisfactionEvents.filter {
            Date().timeIntervalSince($0.date) < 24 * 60 * 60 // Last 24h
        }
        guard !recent.isEmpty else { return 0.5 }
        
        let sum = recent.reduce(0.0) { $0 + $1.level.score }
        return sum / Double(recent.count)
    }
    
    // MARK: - Public Methods
    
    /// Start frustration detection
    func start() {
        setupTapDetection()
        KrevlLogger.debug("FrustrationDetector started")
    }
    
    /// Stop frustration detection
    func stop() {
        if let recognizer = tapGestureRecognizer,
           let window = recognizer.view {
            window.removeGestureRecognizer(recognizer)
        }
        tapGestureRecognizer = nil
        KrevlLogger.debug("FrustrationDetector stopped")
    }
    
    /// Record a frustration signal
    func recordSignal(_ signal: FrustrationSignal, context: String?) {
        switch signal {
        case .rageTaps:
            recordRageTap()
        case .repeatedFailure:
            recordFailure()
        case .deadEnd, .scrollThrashing, .forceQuit, .errorScreenDwell:
            // Direct signals - evaluate immediately
            evaluateFrustration(signals: [signal], context: context)
        }
    }
    
    /// Record a satisfaction event
    func recordSatisfaction(_ level: SatisfactionLevel, event: String) {
        satisfactionEvents.append((level: level, date: Date()))
        
        // Keep only last 100 events
        if satisfactionEvents.count > 100 {
            satisfactionEvents.removeFirst()
        }
        
        KrevlLogger.debug("Satisfaction recorded: \(level.rawValue) for \(event)")
    }
    
    /// Record an error occurrence
    func recordError() {
        recordFailure()
    }
    
    // MARK: - Private Methods
    
    private func recordRageTap() {
        let now = Date()
        recentTaps.append(now)
        
        // Clean old taps
        recentTaps = recentTaps.filter { now.timeIntervalSince($0) < tapWindow }
        
        // Check threshold
        if recentTaps.count >= rageTapThreshold {
            recentTaps.removeAll()
            evaluateFrustration(signals: [.rageTaps], context: currentScreen)
        }
    }
    
    private func recordFailure() {
        let now = Date()
        recentFailures.append(now)
        
        // Clean old failures
        recentFailures = recentFailures.filter { now.timeIntervalSince($0) < failureWindow }
        
        // Check threshold
        if recentFailures.count >= failureThreshold {
            recentFailures.removeAll()
            evaluateFrustration(signals: [.repeatedFailure], context: currentScreen)
        }
    }
    
    private func evaluateFrustration(signals: [FrustrationSignal], context: String?) {
        // Check cooldown
        if let last = lastInterventionTime,
           Date().timeIntervalSince(last) < interventionCooldown {
            KrevlLogger.debug("Frustration detected but in cooldown period")
            return
        }
        
        // Calculate level based on signal weights
        let totalScore = signals.reduce(0) { $0 + $1.weight }
        let level: FrustrationLevel
        
        switch totalScore {
        case 0..<3: level = .low
        case 3..<5: level = .medium
        case 5..<7: level = .high
        default: level = .critical
        }
        
        lastInterventionTime = Date()
        
        KrevlLogger.info("Frustration detected: \(level.rawValue) - signals: \(signals.map { $0.rawValue })")
        
        delegate?.frustrationDetected(level: level, signals: signals, context: context)
    }
    
    private func setupTapDetection() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            // Get the key window
            guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                  let window = windowScene.windows.first else {
                KrevlLogger.warning("Could not find window for tap detection")
                return
            }
            
            let tapRecognizer = RageTapGestureRecognizer { [weak self] in
                self?.recordRageTap()
            }
            tapRecognizer.cancelsTouchesInView = false
            window.addGestureRecognizer(tapRecognizer)
            self.tapGestureRecognizer = tapRecognizer
            
            KrevlLogger.debug("Tap detection setup complete")
        }
    }
}

// MARK: - Rage Tap Gesture Recognizer

/// Custom gesture recognizer that detects all taps without consuming them
private class RageTapGestureRecognizer: UIGestureRecognizer {
    private let onTap: () -> Void
    
    init(onTap: @escaping () -> Void) {
        self.onTap = onTap
        super.init(target: nil, action: nil)
    }
    
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        onTap()
        state = .failed // Don't consume the touch
    }
    
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        state = .failed
    }
    
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        state = .failed
    }
    
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        state = .failed
    }
}

