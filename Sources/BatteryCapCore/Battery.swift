import Foundation
import IOKit.ps

/// The internal battery as macOS reports it.
public struct Battery: Equatable, Sendable {
	public var percent: Int
	public var acAttached: Bool
	public var isCharging: Bool

	public init( percent: Int, acAttached: Bool, isCharging: Bool ) {
		( self.percent, self.acAttached, self.isCharging ) = ( percent, acAttached, isCharging )
	}

	/// Charge is going in. macOS's flag trails the helper's switch by a minute or two, so a switched-off charger
	/// (`allowed == false`) counts at once. Nil means the switch position is unknown.
	public func charging( allowed: Bool? ) -> Bool { acAttached && isCharging && allowed != false }

	public static func read() -> Battery? {
		guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
		      let sources = IOPSCopyPowerSourcesList( info )?.takeRetainedValue() as? [ CFTypeRef ] else { return nil }
		for source in sources {
			guard let d = IOPSGetPowerSourceDescription( info, source )?.takeUnretainedValue() as? [ String: Any ],
			      d[ kIOPSTypeKey ] as? String == kIOPSInternalBatteryType,
			      let current = d[ kIOPSCurrentCapacityKey ] as? Int,
			      let maximum = d[ kIOPSMaxCapacityKey ] as? Int, maximum > 0 else { continue }
			return Battery( percent: current * 100 / maximum,
			                acAttached: d[ kIOPSPowerSourceStateKey ] as? String == kIOPSACPowerValue,
			                isCharging: d[ kIOPSIsChargingKey ] as? Bool ?? false )
		}
		return nil
	}

	/// Calls `handler` on the main run loop whenever the level or the power source changes.
	@MainActor
	public static func observe( _ handler: @escaping @MainActor () -> Void ) {
		final class Box { let run: @MainActor () -> Void; init( _ run: @escaping @MainActor () -> Void ) { self.run = run } }
		let context = Unmanaged.passRetained( Box( handler ) ).toOpaque()
		guard let source = IOPSNotificationCreateRunLoopSource( { context in
			let box = Unmanaged<Box>.fromOpaque( context! ).takeUnretainedValue()
			MainActor.assumeIsolated { box.run() }
		}, context )?.takeRetainedValue() else { return }
		CFRunLoopAddSource( CFRunLoopGetMain(), source, .commonModes )
	}
}
