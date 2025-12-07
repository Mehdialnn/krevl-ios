import Foundation
import UIKit
import StoreKit

/// Main entry point for Krevl SDK
/// 
/// One-line initialization:
/// ```swift
/// Krevl.start("krevl_live_xxx")
/// ```
///
/// Or with options:
/// ```swift
/// Krevl.start("krevl_live_xxx") {
///     $0.interventionMode = .automatic
///     $0.interventionThreshold = .medium
/// }
/// ```
///
/// Then use the SDK features:
/// ```swift
/// // Track screens
/// Krevl.trackScreen("checkout")
///
/// // Show smart review flow
/// Krevl.showReviewFlow()
///
/// // Manual feedback
/// Krevl.showFeedback()
/// ```
public final class Krevl {
    
    // MARK: - Singleton
    
    public static let shared = Krevl()
    private init() {}
    
    // MARK: - Configuration
    
    private var apiKey: String?
    private var options: KrevlOptions = .default
    private var userId: String?
    private var userProperties: [String: Any] = [:]
    private var isConfigured = false
    
    private lazy var eventQueue = EventQueue()
    private lazy var frustrationDetector = FrustrationDetector()
    private lazy var interventionManager = InterventionManager()
    private lazy var reviewFlowManager = ReviewFlowManager()
    private lazy var apiClient = APIClient()
    
    /// SDK Version
    public static let version = "1.0.0"
    
    // MARK: - Initialization
    
    /// One-line initialization - RECOMMENDED
    ///
    /// ```swift
    /// // In AppDelegate or App struct
    /// Krevl.start("krevl_live_xxx")
    /// ```
    ///
    /// With configuration:
    /// ```swift
    /// Krevl.start("krevl_live_xxx") {
    ///     $0.interventionMode = .automatic
    ///     $0.interventionThreshold = .medium
    ///     $0.enableDebugLogging = true
    /// }
    /// ```
    public static func start(_ apiKey: String, configure: ((inout KrevlOptions) -> Void)? = nil) {
        var options = KrevlOptions.default
        configure?(&options)
        self.configure(apiKey: apiKey, options: options)
    }
    
    /// Configure Krevl with your API key
    /// - Parameters:
    ///   - apiKey: Your Krevl API key (starts with `krevl_live_` or `krevl_test_`)
    ///   - options: Configuration options (default: `.default`)
    public static func configure(apiKey: String, options: KrevlOptions = .default) {
        shared.apiKey = apiKey
        shared.options = options
        shared.isConfigured = true
        
        // Configure API client
        shared.apiClient.configure(apiKey: apiKey, baseURL: options.apiEndpoint)
        
        // Start event queue
        shared.eventQueue.start(apiClient: shared.apiClient)
        
        // Start frustration detection if enabled
        if options.interventionMode != .off {
            shared.frustrationDetector.start()
            shared.frustrationDetector.delegate = shared
        }
        
        // Track app launch
        shared.track(event: "app_launched", properties: [
            "sdk_version": "1.0.0",
            "intervention_mode": String(describing: options.interventionMode),
        ])
        
        KrevlLogger.info("Krevl SDK configured successfully")
    }
    
    /// Enable debug logging
    public static func enableDebugLogging(_ enabled: Bool = true) {
        KrevlLogger.isDebugEnabled = enabled
    }
    
    /// Set user identifier for segmentation
    /// - Parameters:
    ///   - id: Unique user identifier
    ///   - properties: Additional user properties (e.g., subscription tier, signup date)
    public static func setUser(id: String, properties: [String: Any] = [:]) {
        shared.userId = id
        shared.userProperties = properties
        shared.track(event: "user_identified", properties: ["user_id": id])
        
        KrevlLogger.debug("User set: \(id)")
    }
    
    /// Clear current user (e.g., on logout)
    public static func clearUser() {
        shared.userId = nil
        shared.userProperties = [:]
        shared.track(event: "user_cleared")
        
        KrevlLogger.debug("User cleared")
    }
    
    // MARK: - Review Flow (The Secret Weapon)
    
    /// Show smart review flow with pre-prompt
    ///
    /// This is the key feature! Instead of showing the App Store review dialog directly,
    /// show a pre-prompt first:
    /// - "Love it!" → Shows App Store review
    /// - "It's okay" → Dismisses or shows feedback
    /// - "Not really" → Shows feedback form
    ///
    /// - Parameters:
    ///   - context: Optional context (e.g., screen name)
    ///   - config: Custom configuration (default: `.default`)
    public static func showReviewFlow(
        context: String? = nil,
        config: ReviewFlowConfig = .default
    ) {
        guard shared.isConfigured else {
            KrevlLogger.warning("Krevl not configured. Call configure(apiKey:) first.")
            return
        }
        
        shared.reviewFlowManager.show(config: config, context: context)
    }
    
    /// Request App Store review using smart timing
    ///
    /// Only shows review if:
    /// - Satisfaction score > 0.5
    /// - At least 7 days since last prompt
    /// - At least 5 events in session
    public static func requestReviewIfAppropriate() {
        guard shared.shouldShowReview() else {
            KrevlLogger.debug("Review not appropriate at this time")
            return
        }
        
        shared.track(event: "review_requested")
        
        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            SKStoreReviewController.requestReview(in: scene)
        }
    }
    
    /// Force request App Store review (bypasses smart logic)
    /// - Parameter force: If true, shows review immediately
    public static func requestReview(force: Bool = false) {
        if force {
            shared.track(event: "review_requested", properties: ["forced": true])
            if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                SKStoreReviewController.requestReview(in: scene)
            }
        } else {
            requestReviewIfAppropriate()
        }
    }
    
    // MARK: - Feedback
    
    /// Show feedback form
    /// - Parameters:
    ///   - type: Pre-selected feedback type (optional)
    ///   - context: Context string (e.g., current screen)
    ///   - metadata: Additional metadata to attach
    public static func showFeedback(
        type: FeedbackType? = nil,
        context: String? = nil,
        metadata: [String: Any]? = nil
    ) {
        guard shared.isConfigured else {
            KrevlLogger.warning("Krevl not configured. Call configure(apiKey:) first.")
            return
        }
        
        shared.interventionManager.showFeedback(
            type: type,
            context: context,
            metadata: metadata,
            source: .manual
        )
    }
    
    /// Submit feedback programmatically (without UI)
    /// - Parameters:
    ///   - type: Feedback type
    ///   - rating: Optional rating (1-5)
    ///   - text: Feedback text
    ///   - context: Context string
    ///   - screenshot: Optional screenshot data
    public static func submitFeedback(
        type: FeedbackType,
        rating: Int? = nil,
        text: String,
        context: String? = nil,
        screenshot: Data? = nil
    ) {
        shared.track(event: "feedback_submitted", properties: [
            "source": "programmatic",
            "type": type.rawValue,
            "rating": rating as Any,
            "text": text,
            "context": context as Any,
        ])
    }
    
    // MARK: - Satisfaction Tracking
    
    /// Track a satisfaction signal
    ///
    /// Call this after key positive/negative moments:
    /// ```swift
    /// // After successful purchase
    /// Krevl.trackSatisfaction(.positive, event: "purchase_completed")
    ///
    /// // After failed action
    /// Krevl.trackSatisfaction(.negative, event: "upload_failed")
    /// ```
    public static func trackSatisfaction(_ level: SatisfactionLevel, event: String) {
        shared.frustrationDetector.recordSatisfaction(level, event: event)
        shared.track(event: "satisfaction_tracked", properties: [
            "level": level.rawValue,
            "trigger_event": event,
        ])
    }
    
    // MARK: - Manual Frustration
    
    /// Show intervention prompt manually
    public static func showFeedbackPrompt(context: String? = nil, metadata: [String: Any]? = nil) {
        guard shared.isConfigured else {
            KrevlLogger.warning("Krevl not configured. Call configure(apiKey:) first.")
            return
        }
        
        shared.interventionManager.showIntervention(
            level: .medium,
            context: context,
            metadata: metadata
        )
    }
    
    /// Track frustration signal manually
    ///
    /// Use this when you detect frustration in your own code:
    /// ```swift
    /// // After 3 failed login attempts
    /// Krevl.trackFrustration(.repeatedFailure, context: "login")
    /// ```
    public static func trackFrustration(_ signal: FrustrationSignal, context: String? = nil) {
        shared.frustrationDetector.recordSignal(signal, context: context)
    }
    
    /// Track an error occurrence
    ///
    /// Calling this multiple times in a short period will trigger frustration detection
    public static func trackError(context: String? = nil) {
        shared.frustrationDetector.recordError()
        shared.track(event: "error_occurred", properties: [
            "context": context as Any
        ])
    }
    
    // MARK: - Screen Tracking
    
    /// Track screen view
    ///
    /// Call this when navigating to a new screen:
    /// ```swift
    /// override func viewDidAppear(_ animated: Bool) {
    ///     super.viewDidAppear(animated)
    ///     Krevl.trackScreen("checkout")
    /// }
    /// ```
    public static func trackScreen(_ name: String) {
        shared.frustrationDetector.currentScreen = name
        SessionManager.shared.recordScreenView()
        shared.track(event: "screen_viewed", properties: ["screen": name])
    }
    
    // MARK: - Generic Event Tracking
    
    /// Track custom event
    /// - Parameters:
    ///   - event: Event name
    ///   - properties: Additional properties
    public static func track(event: String, properties: [String: Any] = [:]) {
        shared.track(event: event, properties: properties)
    }
    
    // MARK: - Internal
    
    internal func track(event: String, properties: [String: Any] = [:]) {
        guard isConfigured else {
            KrevlLogger.debug("Event ignored (not configured): \(event)")
            return
        }
        
        let krevlEvent = KrevlEvent(
            eventType: event,
            sessionId: SessionManager.shared.sessionId,
            deviceId: DeviceInfo.deviceId,
            userId: userId,
            userProperties: userProperties,
            deviceModel: DeviceInfo.model,
            osVersion: DeviceInfo.osVersion,
            appVersion: DeviceInfo.appVersion,
            locale: DeviceInfo.locale,
            payload: properties,
            clientTimestamp: Date()
        )
        
        eventQueue.enqueue(krevlEvent)
    }
    
    private func shouldShowReview() -> Bool {
        // Check satisfaction score
        let score = frustrationDetector.satisfactionScore
        guard score > 0.5 else {
            KrevlLogger.debug("Review blocked: satisfaction score too low (\(score))")
            return false
        }
        
        // Check rate limiting (7 days)
        let lastPrompt = UserDefaults.standard.object(forKey: "krevl_last_review_prompt") as? Date
        if let last = lastPrompt, Date().timeIntervalSince(last) < 7 * 24 * 60 * 60 {
            KrevlLogger.debug("Review blocked: within 7-day cooldown")
            return false
        }
        
        // Check session depth
        guard SessionManager.shared.eventCount > 5 else {
            KrevlLogger.debug("Review blocked: not enough events in session")
            return false
        }
        
        return true
    }
    
    /// Flush all pending events (useful before app termination)
    public static func flush() {
        shared.eventQueue.flush()
    }
}

// MARK: - FrustrationDetectorDelegate

extension Krevl: FrustrationDetectorDelegate {
    func frustrationDetected(level: FrustrationLevel, signals: [FrustrationSignal], context: String?) {
        track(event: "frustration_detected", properties: [
            "level": level.rawValue,
            "signals": signals.map { $0.rawValue },
            "screen": context as Any,
        ])
        
        guard options.interventionMode == .automatic else {
            // For manual mode, notify app via NotificationCenter
            NotificationCenter.default.post(
                name: .krevlFrustrationDetected,
                object: nil,
                userInfo: [
                    "level": level,
                    "signals": signals,
                    "context": context as Any
                ]
            )
            return
        }
        
        // Automatic intervention
        if level.rawScore >= options.interventionThreshold.rawScore {
            interventionManager.showIntervention(level: level, context: context, metadata: nil)
        }
    }
}

// MARK: - Notification Names

public extension Notification.Name {
    /// Posted when frustration is detected (only in manual intervention mode)
    ///
    /// UserInfo contains:
    /// - `level`: FrustrationLevel
    /// - `signals`: [FrustrationSignal]
    /// - `context`: String? (current screen)
    static let krevlFrustrationDetected = Notification.Name("krevl.frustrationDetected")
}

