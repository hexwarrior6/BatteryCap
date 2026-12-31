import Foundation

/// Once a week, charge to 100%. `weekday` follows Calendar: 1 = Sunday ... 7 = Saturday.
public struct Schedule: Codable, Equatable, Sendable {
	public var on: Bool
	public var weekday: Int
	public var hour: Int
	public var minute: Int

	public init( on: Bool = false, weekday: Int = 2, hour: Int = 9, minute: Int = 0 ) {
		( self.on, self.weekday, self.hour, self.minute ) = ( on, weekday, hour, minute )
	}

	public var isValid: Bool { ( 1...7 ).contains( weekday ) && ( 0...23 ).contains( hour ) && ( 0...59 ).contains( minute ) }

	func next( after date: Date, _ calendar: Calendar ) -> Date? {
		calendar.nextDate( after: date, matching: DateComponents( hour: hour, minute: minute, second: 0, weekday: weekday ), matchingPolicy: .nextTime )
	}
}

/// Why the battery is currently being charged past the limit.
public enum FullCharge: String, Codable, Equatable, Sendable { case manual, scheduled }

public enum Command: Codable, Equatable, Sendable {
	case setLimit( on: Bool, value: Int )
	case chargeToFull
	case stopFullCharge
	case setSchedule( Schedule )
}

/// Every charging rule, without hardware: commands and battery readings in, "may the battery charge?" out.
public struct Policy: Codable, Equatable, Sendable {
	public static let limits = 50...90
	public static let defaultLimit = 80
	/// Charging resumes once the level is more than this far below the limit.
	public static let slack = 5

	public private( set ) var limitOn = true
	public private( set ) var limit = Policy.defaultLimit
	public private( set ) var full: FullCharge?
	public private( set ) var schedule = Schedule()
	public private( set ) var nextRun: Date?
	/// Charging towards the limit. Keeps the level from flapping around the limit.
	private var refilling = false

	public init() {}

	/// False when the command's values are out of range; nothing changes then.
	@discardableResult
	public mutating func apply( _ command: Command ) -> Bool {
		switch command {
		case .setLimit( let on, let value ):
			guard Self.limits.contains( value ) else { return false }
			// Raising the limit means "charge up to it now", even from inside the resume band.
			if on, limitOn, value > limit { refilling = true }
			( limitOn, limit ) = ( on, value )
			if !on { ( full, refilling ) = ( nil, false ) }
		case .chargeToFull:
			if limitOn { full = .manual }
		case .stopFullCharge:
			( full, refilling ) = ( nil, false )
		case .setSchedule( let new ):
			guard new.isValid else { return false }
			guard new != schedule else { return true }
			schedule = new
			nextRun = nil
			if !new.on, full == .scheduled { full = nil }
		}
		return true
	}

	/// Advances the schedule and says whether charging should be allowed at this level.
	public mutating func evaluate( percent: Int, now: Date, calendar: Calendar = .current ) -> Bool {
		runSchedule( now: now, calendar: calendar )
		if percent >= 100 { full = nil }
		if !limitOn || full != nil {
			refilling = false
			return true
		}
		if percent >= limit { refilling = false }
		else if percent < limit - Self.slack { refilling = true }
		return refilling
	}

	/// Nothing can stop charging at the limit while the Mac sleeps, so charging is only left on when 100% is wanted.
	public var mayChargeAsleep: Bool { !limitOn || full != nil }

	/// A run missed while the Mac was off or asleep happens on the next call, once.
	private mutating func runSchedule( now: Date, calendar: Calendar ) {
		guard schedule.on else { nextRun = nil; return }
		if let due = nextRun, now >= due, limitOn, full == nil { full = .scheduled }
		// Recompute when unset, passed, or more than a week out (the clock was moved back).
		if nextRun.map( { now >= $0 || $0.timeIntervalSince( now ) > 8 * 86400 } ) ?? true {
			nextRun = schedule.next( after: now, calendar )
		}
	}
}
