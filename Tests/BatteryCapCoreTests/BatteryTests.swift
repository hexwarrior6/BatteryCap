import XCTest
@testable import BatteryCapCore

final class BatteryTests: XCTestCase {
	func testChargingNeedsAdapterFlagAndAnOpenSwitch() {
		let plugged = Battery( percent: 80, acAttached: true, isCharging: true )
		XCTAssertTrue( plugged.charging( allowed: true ) )
		XCTAssertTrue( plugged.charging( allowed: nil ), "helper unknown: trust macOS" )
		XCTAssertFalse( plugged.charging( allowed: false ), "flag still trailing after a pause" )
		XCTAssertFalse( Battery( percent: 80, acAttached: true, isCharging: false ).charging( allowed: true ) )
		XCTAssertFalse( Battery( percent: 80, acAttached: false, isCharging: true ).charging( allowed: true ) )
	}
}
