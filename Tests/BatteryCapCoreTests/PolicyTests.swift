import XCTest
@testable import BatteryCapCore

final class PolicyTests: XCTestCase {
	private var calendar: Calendar = {
		var c = Calendar( identifier: .gregorian )
		c.timeZone = TimeZone( identifier: "UTC" )!
		return c
	}()
	// Monday 2027-01-04 08:00 UTC
	private let monday8 = Date( timeIntervalSince1970: 1_799_049_600 )
	private let hour = 3600.0, day = 86400.0

	private func allow( _ p: inout Policy, _ percent: Int, _ date: Date? = nil ) -> Bool {
		p.evaluate( percent: percent, now: date ?? monday8, calendar: calendar )
	}

	func testChargesToLimitThenWaitsForTheResumeBand() {
		var p = Policy()
		XCTAssertTrue( allow( &p, 50 ) )
		XCTAssertTrue( allow( &p, 79 ) )
		XCTAssertFalse( allow( &p, 80 ) )
		XCTAssertFalse( allow( &p, 75 ), "inside the band stays paused" )
		XCTAssertTrue( allow( &p, 74 ) )
		XCTAssertTrue( allow( &p, 77 ), "once resumed, continues to the limit" )
		XCTAssertFalse( allow( &p, 81 ) )
	}

	func testStartingInsideTheBandHolds() {
		var p = Policy()
		XCTAssertFalse( allow( &p, 77 ) )
	}

	func testRaisingTheLimitChargesAtOnceAndLoweringPauses() {
		var p = Policy()
		p.apply( .setLimit( on: true, value: 70 ) )
		XCTAssertFalse( allow( &p, 70 ) )
		p.apply( .setLimit( on: true, value: 80 ) )
		XCTAssertTrue( allow( &p, 77 ) )
		p.apply( .setLimit( on: true, value: 60 ) )
		XCTAssertFalse( allow( &p, 77 ) )
	}

	func testLimitOffAlwaysCharges() {
		var p = Policy()
		p.apply( .setLimit( on: false, value: 80 ) )
		XCTAssertTrue( allow( &p, 95 ) )
		XCTAssertTrue( p.mayChargeAsleep )
		p.apply( .chargeToFull )
		XCTAssertNil( p.full, "nothing to override" )
	}

	func testOutOfRangeValuesAreRefused() {
		var p = Policy()
		XCTAssertFalse( p.apply( .setLimit( on: true, value: 20 ) ) )
		XCTAssertFalse( p.apply( .setLimit( on: true, value: 100 ) ) )
		XCTAssertFalse( p.apply( .setSchedule( Schedule( on: true, weekday: 8 ) ) ) )
		XCTAssertEqual( p, Policy() )
	}

	func testChargeToFullEndsAt100() {
		var p = Policy()
		XCTAssertFalse( allow( &p, 80 ) )
		p.apply( .chargeToFull )
		XCTAssertTrue( allow( &p, 90 ) )
		XCTAssertTrue( p.mayChargeAsleep )
		XCTAssertFalse( allow( &p, 100 ) )
		XCTAssertNil( p.full )
		XCTAssertFalse( p.mayChargeAsleep )
	}

	func testStoppingAFullChargeGoesBackToTheLimit() {
		var p = Policy()
		p.apply( .chargeToFull )
		XCTAssertTrue( allow( &p, 90 ) )
		p.apply( .stopFullCharge )
		XCTAssertFalse( allow( &p, 90 ) )
	}

	func testScheduleFiresOnceAtItsTime() {
		var p = Policy()
		p.apply( .setSchedule( Schedule( on: true, weekday: 2, hour: 9 ) ) )
		XCTAssertFalse( allow( &p, 80 ) )
		XCTAssertEqual( p.nextRun, monday8 + hour )
		XCTAssertTrue( allow( &p, 80, monday8 + hour ) )
		XCTAssertEqual( p.full, .scheduled )
		XCTAssertEqual( p.nextRun, monday8 + hour + 7 * day )
		XCTAssertFalse( allow( &p, 100, monday8 + 2 * hour ) )
		XCTAssertNil( p.full, "does not restart the same day" )
	}

	func testMissedRunsHappenOnceAfterwards() {
		var p = Policy()
		p.apply( .setSchedule( Schedule( on: true, weekday: 2, hour: 9 ) ) )
		_ = allow( &p, 80 )
		XCTAssertTrue( allow( &p, 80, monday8 + 16 * day ) )
		XCTAssertEqual( p.nextRun, monday8 + hour + 21 * day )
	}

	func testTurningTheScheduleOffEndsOnlyAScheduledCharge() {
		var p = Policy()
		let schedule = Schedule( on: true, weekday: 2, hour: 9 )
		p.apply( .setSchedule( schedule ) )
		_ = allow( &p, 80 )
		_ = allow( &p, 80, monday8 + hour )
		p.apply( .setSchedule( Schedule() ) )
		XCTAssertNil( p.full )
		p.apply( .chargeToFull )
		p.apply( .setSchedule( schedule ) )
		XCTAssertEqual( p.full, .manual )
	}

	func testAClockMovedBackDoesNotStallTheSchedule() {
		var p = Policy()
		p.apply( .setSchedule( Schedule( on: true, weekday: 2, hour: 9 ) ) )
		_ = allow( &p, 80, monday8 + 70 * day )
		_ = allow( &p, 80 )
		XCTAssertEqual( p.nextRun, monday8 + hour )
	}

	func testSurvivesSaving() throws {
		var p = Policy()
		p.apply( .setLimit( on: true, value: 60 ) )
		_ = allow( &p, 30 )
		var restored = try JSONDecoder().decode( Policy.self, from: JSONEncoder().encode( p ) )
		XCTAssertEqual( restored, p )
		XCTAssertTrue( allow( &restored, 57 ), "still refilling after a restart" )
	}
}
