import Foundation

public let helperLabel = "com.hexwarrior6.batterycap.helper"

/// Everything the app shows. The helper owns all settings; the app keeps no copy.
public struct Status: Codable, Equatable, Sendable {
	public var percent: Int
	public var acAttached: Bool
	public var isCharging: Bool
	/// What the hardware currently says. Nil when this Mac has no supported charge switch.
	public var chargingAllowed: Bool?
	/// The hardware does not match what the policy asked for.
	public var controlFailed: Bool
	public var policy: Policy

	public init( percent: Int, acAttached: Bool, isCharging: Bool, chargingAllowed: Bool?, controlFailed: Bool, policy: Policy ) {
		( self.percent, self.acAttached, self.isCharging ) = ( percent, acAttached, isCharging )
		( self.chargingAllowed, self.controlFailed, self.policy ) = ( chargingAllowed, controlFailed, policy )
	}
}

/// One call: optionally run a JSON `Command`, always answer with a JSON `Status` (nil if the command was refused).
@objc( BatteryCapHelper ) public protocol HelperProtocol {
	func perform( _ command: Data?, reply: @escaping @Sendable ( Data? ) -> Void )
}
