# Krevl iOS SDK

Review infrastructure for iOS apps. Detect user frustration, prevent bad reviews, and capture actionable feedback.

[![Swift Package Manager](https://img.shields.io/badge/Swift_Package_Manager-compatible-orange?style=flat-square)](https://swift.org/package-manager/)
[![Platform](https://img.shields.io/badge/platform-iOS%2015%2B-blue?style=flat-square)](https://developer.apple.com/ios/)
[![License](https://img.shields.io/badge/license-MIT-green?style=flat-square)](LICENSE)

## Installation

### Swift Package Manager (Recommended)

Add Krevl to your project in Xcode:

1. Go to **File → Add Package Dependencies**
2. Enter the repository URL:
   ```
   https://github.com/Mehdialnn/krevl-ios
   ```
3. Select version `1.0.0` or later

Or add it to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/Mehdialnn/krevl-ios", from: "1.0.0")
]
```

## Quick Start

### One-Line Setup

```swift
import Krevl

@main
struct MyApp: App {
    init() {
        // That's it! 🎉
        Krevl.start("krevl_live_xxx")
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
```

### With Configuration

```swift
Krevl.start("krevl_live_xxx") {
    $0.interventionMode = .automatic
    $0.interventionThreshold = .medium
    $0.enableDebugLogging = true
}
```

## Features

### Frustration Detection

Krevl automatically detects user frustration through:
- **Rage taps** - Rapid, repeated taps
- **Repeated failures** - Failed actions
- **Behavioral patterns** - Navigation issues

```swift
// Track a failure manually
Krevl.trackError(context: "payment_failed")

// Track satisfaction signals
Krevl.trackSatisfaction(.positive, event: "purchase_completed")
Krevl.trackSatisfaction(.negative, event: "upload_failed")
```

### Smart Review Flow

Pre-prompt users before showing the App Store review:

```swift
// After a positive moment
Krevl.showReviewFlow()

// Response handling is automatic:
// - "Love it!" → App Store review
// - "It's okay" → Dismissed
// - "Not really" → Feedback form
```

### Screen Tracking

```swift
override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    Krevl.trackScreen("checkout")
}
```

### User Identification

```swift
// After login
Krevl.setUser(id: "user_123", properties: [
    "plan": "premium",
    "signup_date": "2024-01-15"
])

// On logout
Krevl.clearUser()
```

### Manual Feedback

```swift
// Show feedback form
Krevl.showFeedback(type: .bug, context: "settings_screen")

// Or submit programmatically
Krevl.submitFeedback(
    type: .suggestion,
    text: "Would love dark mode!",
    context: "appearance_settings"
)
```

## Configuration Options

```swift
Krevl.start("krevl_live_xxx") {
    // Intervention mode
    $0.interventionMode = .automatic  // .automatic, .manual, .off
    
    // Frustration threshold for intervention
    $0.interventionThreshold = .medium  // .low, .medium, .high
    
    // Debug logging
    $0.enableDebugLogging = true
}
```

## Requirements

- iOS 15.0+
- Xcode 14.0+
- Swift 5.7+

## Documentation

Full documentation available at [docs.krevl.com](https://krevl.com/docs)

## License

MIT License - see [LICENSE](LICENSE) for details.

## Support

- 📧 Email: hello@krevl.com
- 📖 Docs: [krevl.com/docs](https://krevl.com/docs)
- 🐛 Issues: [GitHub Issues](https://github.com/Mehdialnn/krevl-ios/issues)
