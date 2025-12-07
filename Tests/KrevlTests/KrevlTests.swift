import XCTest
@testable import Krevl

final class KrevlTests: XCTestCase {
    
    override func setUp() {
        super.setUp()
        // Configure Krevl for testing
        let options = Krevl.options()
            .apiEndpoint("http://localhost:3001")
            .interventionMode(.off)
            .build()
        
        Krevl.configure(apiKey: "krevl_test_xxx", options: options)
    }
    
    func testVersionExists() {
        XCTAssertFalse(Krevl.version.isEmpty)
    }
    
    func testDeviceInfo() {
        // Device ID should be consistent
        let id1 = DeviceInfo.deviceId
        let id2 = DeviceInfo.deviceId
        XCTAssertEqual(id1, id2)
        
        // OS version should not be empty
        XCTAssertFalse(DeviceInfo.osVersion.isEmpty)
        
        // App version should exist
        XCTAssertFalse(DeviceInfo.appVersion.isEmpty)
    }
    
    func testSessionManager() {
        let sessionId = SessionManager.shared.sessionId
        XCTAssertFalse(sessionId.isEmpty)
        
        // Event count should start at 0 (or low if already configured)
        let initialCount = SessionManager.shared.eventCount
        SessionManager.shared.recordEvent()
        XCTAssertEqual(SessionManager.shared.eventCount, initialCount + 1)
    }
    
    func testFrustrationLevels() {
        XCTAssertEqual(FrustrationLevel.low.rawScore, 1)
        XCTAssertEqual(FrustrationLevel.medium.rawScore, 2)
        XCTAssertEqual(FrustrationLevel.high.rawScore, 3)
        XCTAssertEqual(FrustrationLevel.critical.rawScore, 4)
    }
    
    func testFrustrationSignalWeights() {
        XCTAssertEqual(FrustrationSignal.rageTaps.weight, 3)
        XCTAssertEqual(FrustrationSignal.repeatedFailure.weight, 4)
        XCTAssertEqual(FrustrationSignal.forceQuit.weight, 5)
    }
    
    func testSatisfactionLevels() {
        XCTAssertEqual(SatisfactionLevel.positive.score, 1.0)
        XCTAssertEqual(SatisfactionLevel.negative.score, 0.0)
    }
    
    func testReviewFlowConfigDefault() {
        let config = ReviewFlowConfig.default
        XCTAssertEqual(config.title, "Enjoying the app?")
        XCTAssertEqual(config.positiveOption, "Love it! 😍")
        XCTAssertEqual(config.neutralOption, "It's okay 😐")
        XCTAssertEqual(config.negativeOption, "Not really 😞")
    }
    
    func testKrevlOptionsBuilder() {
        let options = Krevl.options()
            .interventionMode(.manual)
            .interventionThreshold(.high)
            .smartPrompts(false)
            .analytics(true)
            .apiEndpoint("https://custom.api.com")
            .build()
        
        XCTAssertEqual(options.interventionThreshold, .high)
        XCTAssertEqual(options.enableSmartPrompts, false)
        XCTAssertEqual(options.enableAnalytics, true)
        XCTAssertEqual(options.apiEndpoint, "https://custom.api.com")
    }
    
    func testAnyCodableEncoding() throws {
        let codable = AnyCodable("test")
        let encoder = JSONEncoder()
        let data = try encoder.encode(codable)
        let string = String(data: data, encoding: .utf8)
        XCTAssertEqual(string, "\"test\"")
        
        let intCodable = AnyCodable(42)
        let intData = try encoder.encode(intCodable)
        let intString = String(data: intData, encoding: .utf8)
        XCTAssertEqual(intString, "42")
    }
}

