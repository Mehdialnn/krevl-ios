import Foundation
import UIKit

/// Device information utilities
enum DeviceInfo {
    
    /// Unique device identifier (persisted across app launches)
    static var deviceId: String {
        let key = "krevl_device_id"
        if let existing = UserDefaults.standard.string(forKey: key) {
            return existing
        }
        let newId = UUID().uuidString
        UserDefaults.standard.set(newId, forKey: key)
        return newId
    }
    
    /// Device model (e.g., "iPhone14,2")
    static var model: String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let machineMirror = Mirror(reflecting: systemInfo.machine)
        let identifier = machineMirror.children.reduce("") { identifier, element in
            guard let value = element.value as? Int8, value != 0 else { return identifier }
            return identifier + String(UnicodeScalar(UInt8(value)))
        }
        return identifier
    }
    
    /// iOS version (e.g., "17.0")
    static var osVersion: String {
        UIDevice.current.systemVersion
    }
    
    /// App version from bundle (e.g., "1.0.0")
    static var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "unknown"
    }
    
    /// Build number from bundle
    static var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "unknown"
    }
    
    /// Full version string (e.g., "1.0.0 (123)")
    static var fullVersion: String {
        "\(appVersion) (\(buildNumber))"
    }
    
    /// Device locale (e.g., "en_US")
    static var locale: String {
        Locale.current.identifier
    }
    
    /// Device language (e.g., "en")
    static var language: String {
        Locale.current.language.languageCode?.identifier ?? "en"
    }
    
    /// Screen size
    static var screenSize: CGSize {
        UIScreen.main.bounds.size
    }
    
    /// Whether device is iPad
    static var isIPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }
    
    /// Device name (user-friendly)
    static var deviceName: String {
        UIDevice.current.name
    }
}

