import Foundation
import os.log

/// Internal logging for Krevl SDK
enum KrevlLogger {
    
    private static let subsystem = "com.krevl.sdk"
    
    private static let logger = Logger(subsystem: subsystem, category: "Krevl")
    
    /// Whether debug logging is enabled
    static var isDebugEnabled: Bool = false
    
    /// Log debug message
    static func debug(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        guard isDebugEnabled else { return }
        let filename = (file as NSString).lastPathComponent
        logger.debug("[\(filename):\(line)] \(message)")
    }
    
    /// Log info message
    static func info(_ message: String) {
        logger.info("\(message)")
    }
    
    /// Log warning message
    static func warning(_ message: String) {
        logger.warning("⚠️ \(message)")
    }
    
    /// Log error message
    static func error(_ message: String, error: Error? = nil) {
        if let error = error {
            logger.error("❌ \(message): \(error.localizedDescription)")
        } else {
            logger.error("❌ \(message)")
        }
    }
}

