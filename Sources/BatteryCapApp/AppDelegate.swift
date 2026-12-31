import AppKit
import BatteryCapCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

	private let model = AppModel()
	private var statusController: StatusItemController?

	func applicationDidFinishLaunching( _ notification: Notification ) {
		let controller = StatusItemController( model: model )
		statusController = controller
		model.start()
		// Development hook: `open BatteryCap.app --args --show-menu` opens the menu for screenshots.
		if CommandLine.arguments.contains( "--show-menu" ) {
			// A timer, not the main queue: menu tracking inside a main-queue block would stall model updates.
			Timer.scheduledTimer( withTimeInterval: 1.2, repeats: false ) { [ weak controller ] _ in
				MainActor.assumeIsolated { controller?.showMenu() }
			}
		}
	}
}
