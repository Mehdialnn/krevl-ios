import Foundation

// MARK: - Configuration

public struct KrevlOptions {
    public var interventionMode: InterventionMode
    public var interventionThreshold: FrustrationLevel
    public var enableSmartPrompts: Bool
    public var enableAnalytics: Bool
    public var apiEndpoint: String
    
    public static let `default` = KrevlOptions(
        interventionMode: .automatic,
        interventionThreshold: .medium,
        enableSmartPrompts: true,
        enableAnalytics: true,
        apiEndpoint: "https://api.krevl.com"
    )
    
    public init(
        interventionMode: InterventionMode = .automatic,
        interventionThreshold: FrustrationLevel = .medium,
        enableSmartPrompts: Bool = true,
        enableAnalytics: Bool = true,
        apiEndpoint: String = "https://api.krevl.com"
    ) {
        self.interventionMode = interventionMode
        self.interventionThreshold = interventionThreshold
        self.enableSmartPrompts = enableSmartPrompts
        self.enableAnalytics = enableAnalytics
        self.apiEndpoint = apiEndpoint
    }
}

public enum InterventionMode: Sendable {
    case automatic  // SDK handles everything
    case manual     // App controls when to show
    case off        // No interventions
}

// MARK: - Frustration

public enum FrustrationLevel: String, Sendable {
    case low
    case medium
    case high
    case critical
    
    public var rawScore: Int {
        switch self {
        case .low: return 1
        case .medium: return 2
        case .high: return 3
        case .critical: return 4
        }
    }
}

public enum FrustrationSignal: String, Sendable {
    case rageTaps = "rage_taps"
    case repeatedFailure = "repeated_failure"
    case deadEnd = "dead_end"
    case scrollThrashing = "scroll_thrashing"
    case forceQuit = "force_quit"
    case errorScreenDwell = "error_screen_dwell"
    
    public var weight: Int {
        switch self {
        case .rageTaps: return 3
        case .repeatedFailure: return 4
        case .deadEnd: return 2
        case .scrollThrashing: return 1
        case .forceQuit: return 5
        case .errorScreenDwell: return 2
        }
    }
}

// MARK: - Satisfaction

public enum SatisfactionLevel: String, Sendable {
    case positive
    case negative
    
    public var score: Double {
        switch self {
        case .positive: return 1.0
        case .negative: return 0.0
        }
    }
}

// MARK: - Feedback

public enum FeedbackType: String, Sendable {
    case bug
    case idea
    case question
    case other
}

public enum FeedbackSource: String, Sendable {
    case intervention
    case manual
    case prompted
    case review_flow
}

// MARK: - Review Flow

public struct ReviewFlowConfig {
    public var title: String
    public var message: String?
    public var positiveOption: String
    public var neutralOption: String
    public var negativeOption: String
    public var onPositive: ReviewFlowAction
    public var onNeutral: ReviewFlowAction
    public var onNegative: ReviewFlowAction
    
    public static let `default` = ReviewFlowConfig(
        title: "Enjoying the app?",
        message: nil,
        positiveOption: "Love it! 😍",
        neutralOption: "It's okay 😐",
        negativeOption: "Not really 😞",
        onPositive: .appStoreReview,
        onNeutral: .dismiss,
        onNegative: .feedbackForm(prompt: "We're sorry to hear that. What could we improve?")
    )
    
    public init(
        title: String,
        message: String? = nil,
        positiveOption: String,
        neutralOption: String,
        negativeOption: String,
        onPositive: ReviewFlowAction,
        onNeutral: ReviewFlowAction,
        onNegative: ReviewFlowAction
    ) {
        self.title = title
        self.message = message
        self.positiveOption = positiveOption
        self.neutralOption = neutralOption
        self.negativeOption = negativeOption
        self.onPositive = onPositive
        self.onNeutral = onNeutral
        self.onNegative = onNegative
    }
}

public enum ReviewFlowAction {
    case appStoreReview
    case dismiss
    case feedbackForm(prompt: String)
    case custom(() -> Void)
}

// MARK: - Events

struct KrevlEvent: Codable {
    let eventType: String
    let sessionId: String?
    let deviceId: String?
    let userId: String?
    let userProps: [String: AnyCodable]?
    let deviceModel: String?
    let osVersion: String?
    let appVersion: String?
    let locale: String?
    let payload: [String: AnyCodable]
    let clientTimestamp: String
    
    init(
        eventType: String,
        sessionId: String?,
        deviceId: String?,
        userId: String?,
        userProperties: [String: Any]?,
        deviceModel: String?,
        osVersion: String?,
        appVersion: String?,
        locale: String?,
        payload: [String: Any],
        clientTimestamp: Date
    ) {
        self.eventType = eventType
        self.sessionId = sessionId
        self.deviceId = deviceId
        self.userId = userId
        self.userProps = userProperties?.compactMapValues { AnyCodable($0) }
        self.deviceModel = deviceModel
        self.osVersion = osVersion
        self.appVersion = appVersion
        self.locale = locale
        self.payload = payload.compactMapValues { AnyCodable($0) }
        
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        self.clientTimestamp = formatter.string(from: clientTimestamp)
    }
}

// MARK: - AnyCodable Helper

struct AnyCodable: Codable {
    let value: Any
    
    init(_ value: Any) {
        self.value = value
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let string = try? container.decode(String.self) {
            value = string
        } else if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let array = try? container.decode([AnyCodable].self) {
            value = array.map { $0.value }
        } else if let dict = try? container.decode([String: AnyCodable].self) {
            value = dict.mapValues { $0.value }
        } else {
            value = ""
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        if let string = value as? String {
            try container.encode(string)
        } else if let int = value as? Int {
            try container.encode(int)
        } else if let double = value as? Double {
            try container.encode(double)
        } else if let bool = value as? Bool {
            try container.encode(bool)
        } else if let array = value as? [Any] {
            try container.encode(array.map { AnyCodable($0) })
        } else if let dict = value as? [String: Any] {
            try container.encode(dict.mapValues { AnyCodable($0) })
        } else {
            try container.encode(String(describing: value))
        }
    }
}

