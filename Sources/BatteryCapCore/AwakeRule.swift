import Foundation

/// Whether to keep the Mac from idle sleeping so it can reach the limit: going to sleep pauses charging.
public struct AwakeRule: Sendable {
	/// How long charging may be allowed with nothing going in before giving up, so a charger that
	/// macOS holds back cannot keep the Mac awake for good.
	public static let patience: TimeInterval = 600

	private var lastProgress: Date?

	public init() {}

	/// `refilling`: on the adapter and charging towards the limit.
	public mutating func keepAwake( refilling: Bool, isCharging: Bool, now: Date ) -> Bool {
		guard refilling else { lastProgress = nil; return false }
		if isCharging || lastProgress == nil { lastProgress = now }
		return now.timeIntervalSince( lastProgress! ) < Self.patience
	}
}
