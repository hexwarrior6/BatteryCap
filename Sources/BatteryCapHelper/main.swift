import Foundation
import BatteryCapCore

// Used by the uninstaller: switch charging back on and quit.
if CommandLine.arguments.contains( "--restore" ) {
	exit( ChargeSwitch()?.set( true ) == false ? 1 : 0 )
}

// The process's initial thread is the main thread, so main-actor code can run here directly.
let delegate = MainActor.assumeIsolated {
	let daemon = Daemon()
	daemon.start()
	return Listener( daemon: daemon )
}
let listener = NSXPCListener( machServiceName: helperLabel )
listener.delegate = delegate
listener.resume()
RunLoop.main.run()
