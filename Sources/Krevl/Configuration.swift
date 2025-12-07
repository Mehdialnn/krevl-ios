import Foundation

// Re-export all public types for convenience
// Users can import just `Krevl` and access all types

// This file exists to ensure all public API is exported properly
// and to provide any additional configuration utilities

public extension Krevl {
    
    /// SDK version
    static var version: String { "1.0.0" }
    
    /// Create custom options with builder pattern
    static func options() -> KrevlOptionsBuilder {
        KrevlOptionsBuilder()
    }
}

/// Builder for KrevlOptions
public final class KrevlOptionsBuilder {
    private var interventionMode: InterventionMode = .automatic
    private var interventionThreshold: FrustrationLevel = .medium
    private var enableSmartPrompts: Bool = true
    private var enableAnalytics: Bool = true
    private var apiEndpoint: String = "https://api.krevl.com"
    
    public init() {}
    
    /// Set intervention mode
    @discardableResult
    public func interventionMode(_ mode: InterventionMode) -> Self {
        self.interventionMode = mode
        return self
    }
    
    /// Set intervention threshold
    @discardableResult
    public func interventionThreshold(_ threshold: FrustrationLevel) -> Self {
        self.interventionThreshold = threshold
        return self
    }
    
    /// Enable/disable smart prompts
    @discardableResult
    public func smartPrompts(_ enabled: Bool) -> Self {
        self.enableSmartPrompts = enabled
        return self
    }
    
    /// Enable/disable analytics
    @discardableResult
    public func analytics(_ enabled: Bool) -> Self {
        self.enableAnalytics = enabled
        return self
    }
    
    /// Set custom API endpoint (for testing)
    @discardableResult
    public func apiEndpoint(_ endpoint: String) -> Self {
        self.apiEndpoint = endpoint
        return self
    }
    
    /// Build the options
    public func build() -> KrevlOptions {
        KrevlOptions(
            interventionMode: interventionMode,
            interventionThreshold: interventionThreshold,
            enableSmartPrompts: enableSmartPrompts,
            enableAnalytics: enableAnalytics,
            apiEndpoint: apiEndpoint
        )
    }
}

