import Foundation
import IOKit
import IOKit.pwr_mgt
import SystemConfiguration
import BatteryCapCore

/// Runs the policy against the hardware: on battery changes, on a slow timer, around sleep and on app requests.
@MainActor
final class Daemon {
	private static let folder = URL( fileURLWithPath: "/var/db/com.hexwarrior6.batterycap" )
	private static let file = folder.appendingPathComponent( "policy.json" )

	private let chargeSwitch = ChargeSwitch()
	private var policy = ( try? JSONDecoder().decode( Policy.self, from: Data( contentsOf: Daemon.file ) ) ) ?? Policy()
	private var saved: Policy?
	private var asleep = false
	private var failed = false
	private var awakeRule = AwakeRule()
	private var awakeAssertion: IOPMAssertionID?

	private var powerPort: io_connect_t = 0
	private var powerNotifier: io_object_t = 0
	private var signals: [ DispatchSourceSignal ] = []

	func start() {
		log( chargeSwitch == nil ? "started: no charge switch on this Mac" : "started" )
		Battery.observe { [ weak self ] in self?.update() }
		Timer.scheduledTimer( withTimeInterval: 30, repeats: true ) { [ weak self ] _ in
			MainActor.assumeIsolated { _ = self?.update() }
		}
		watchSleep()
		restoreOnExit()
		update()
	}

	func perform( _ command: Command? ) -> Status? {
		if let command {
			// Someone is using the menu, so the Mac is awake. Plain polls can happen in a dark wake and don't count.
			asleep = false
			guard policy.apply( command ) else { return nil }
			log( "\( command )" )
		}
		return update()
	}

	@discardableResult
	private func update() -> Status? {
		guard let battery = Battery.read() else { return nil }
		var allow = policy.evaluate( percent: battery.percent, now: Date() )
		if asleep, !policy.mayChargeAsleep { allow = false }
		set( allow, percent: battery.percent )
		let refilling = allow && !failed && chargeSwitch != nil && battery.acAttached && !policy.mayChargeAsleep
		keepAwake( awakeRule.keepAwake( refilling: refilling, isCharging: battery.isCharging, now: Date() ) )
		save()
		return Status( percent: battery.percent, acAttached: battery.acAttached, isCharging: battery.isCharging,
		               chargingAllowed: chargeSwitch?.isOn, controlFailed: failed, policy: policy )
	}

	private func set( _ allow: Bool, percent: Int ) {
		guard let chargeSwitch, chargeSwitch.isOn != allow else { failed = false; return }
		failed = !chargeSwitch.set( allow )
		log( "charging \( allow ? "on" : "off" ) at \( percent )%\( failed ? " FAILED" : "" )" )
	}

	/// Holds off idle sleep only: the display still sleeps, and closing the lid or choosing Sleep still works.
	private func keepAwake( _ on: Bool ) {
		if on, awakeAssertion == nil {
			var id = IOPMAssertionID( 0 )
			guard IOPMAssertionCreateWithName( kIOPMAssertPreventUserIdleSystemSleep as CFString, IOPMAssertionLevel( kIOPMAssertionLevelOn ),
			                                   "BatteryCap: charging to the limit" as CFString, &id ) == kIOReturnSuccess else { return }
			awakeAssertion = id
			log( "holding off idle sleep" )
		} else if !on, let id = awakeAssertion {
			IOPMAssertionRelease( id )
			awakeAssertion = nil
			log( "idle sleep allowed again" )
		}
	}

	private func save() {
		guard policy != saved else { return }
		do {
			try FileManager.default.createDirectory( at: Self.folder, withIntermediateDirectories: true )
			try JSONEncoder().encode( policy ).write( to: Self.file, options: .atomic )
			saved = policy
		} catch {
			log( "save failed: \( error.localizedDescription )" )
		}
	}

	private func watchSleep() {
		var port: IONotificationPortRef?
		powerPort = IORegisterForSystemPower( Unmanaged.passUnretained( self ).toOpaque(), &port, { context, _, message, argument in
			let daemon = Unmanaged<Daemon>.fromOpaque( context! ).takeUnretainedValue()
			let id = Int( bitPattern: argument )
			MainActor.assumeIsolated { daemon.power( message, id ) }
		}, &powerNotifier )
		if let port { CFRunLoopAddSource( CFRunLoopGetMain(), IONotificationPortGetRunLoopSource( port ).takeUnretainedValue(), .commonModes ) }
	}

	/// The kIOMessage constants are C macros Swift does not import.
	private func power( _ message: UInt32, _ id: Int ) {
		switch message {
		case 0xe000_0270: // can the system sleep?
			IOAllowPowerChange( powerPort, id )
		case 0xe000_0280: // will sleep
			asleep = true
			update()
			IOAllowPowerChange( powerPort, id )
		case 0xe000_0290, 0xe000_0300: // will not sleep, has powered on
			asleep = false
			update()
		default:
			break
		}
	}

	/// Uninstall, update or shutdown: leave the Mac charging as it would without BatteryCap.
	private func restoreOnExit() {
		for number in [ SIGTERM, SIGINT ] {
			signal( number, SIG_IGN )
			let source = DispatchSource.makeSignalSource( signal: number, queue: .main )
			source.setEventHandler { [ weak self ] in
				MainActor.assumeIsolated { _ = self?.chargeSwitch?.set( true ) }
				log( "exiting, charging restored" )
				exit( 0 )
			}
			source.resume()
			signals.append( source )
		}
	}
}

/// XPC front door. Only the user at the screen (or root) may connect.
final class Listener: NSObject, NSXPCListenerDelegate, HelperProtocol, @unchecked Sendable {
	private let daemon: Daemon

	init( daemon: Daemon ) { self.daemon = daemon }

	func listener( _ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection ) -> Bool {
		var console: uid_t = 0
		_ = SCDynamicStoreCopyConsoleUser( nil, &console, nil )
		guard connection.effectiveUserIdentifier == console || connection.effectiveUserIdentifier == 0 else { return false }
		connection.exportedInterface = NSXPCInterface( with: HelperProtocol.self )
		connection.exportedObject = self
		connection.resume()
		return true
	}

	func perform( _ data: Data?, reply: @escaping @Sendable ( Data? ) -> Void ) {
		DispatchQueue.main.async {
			MainActor.assumeIsolated {
				var command: Command?
				if let data {
					guard let decoded = try? JSONDecoder().decode( Command.self, from: data ) else { return reply( nil ) }
					command = decoded
				}
				reply( self.daemon.perform( command ).flatMap { try? JSONEncoder().encode( $0 ) } )
			}
		}
	}
}

/// launchd sends stderr to /Library/Logs/BatteryCap.log.
func log( _ message: String ) {
	FileHandle.standardError.write( Data( "\( Date().ISO8601Format() ) \( message )\n".utf8 ) )
}
