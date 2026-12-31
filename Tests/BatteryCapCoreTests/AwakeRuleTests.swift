import XCTest
@testable import BatteryCapCore

final class AwakeRuleTests: XCTestCase {
	private let start = Date( timeIntervalSince1970: 0 )

	func testStaysAwakeOnlyWhileRefilling() {
		var rule = AwakeRule()
		XCTAssertTrue( rule.keepAwake( refilling: true, isCharging: false, now: start ), "macOS's flag trails the switch" )
		XCTAssertTrue( rule.keepAwake( refilling: true, isCharging: true, now: start + 3600 ) )
		XCTAssertFalse( rule.keepAwake( refilling: false, isCharging: true, now: start + 3601 ) )
	}

	func testGivesUpWhenNothingGoesIn() {
		var rule = AwakeRule()
		XCTAssertTrue( rule.keepAwake( refilling: true, isCharging: false, now: start ) )
		XCTAssertFalse( rule.keepAwake( refilling: true, isCharging: false, now: start + AwakeRule.patience ) )
		XCTAssertTrue( rule.keepAwake( refilling: true, isCharging: true, now: start + 2 * AwakeRule.patience ), "charging again" )
		XCTAssertFalse( rule.keepAwake( refilling: false, isCharging: false, now: start + 3 * AwakeRule.patience ) )
		XCTAssertTrue( rule.keepAwake( refilling: true, isCharging: false, now: start + 4 * AwakeRule.patience ), "a new session" )
	}
}
