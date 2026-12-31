import AppKit
import BatteryCapCore

/// Owns the menu bar item: its icon, and where its menu opens.
@MainActor
final class StatusItemController: NSObject {

	private let model: AppModel
	private let statusItem = NSStatusBar.system.statusItem( withLength: NSStatusItem.variableLength )
	private let menuController: MenuController
	private var iconKey = ""

	init( model: AppModel ) {
		self.model = model
		menuController = MenuController( model: model )
		super.init()
		statusItem.button?.target = self
		statusItem.button?.action = #selector( showMenu )
		statusItem.button?.sendAction( on: [ .leftMouseDown, .rightMouseDown ] )
		model.onChange = [ { [ weak self ] in self?.updateIcon() }, { [ weak self ] in self?.menuController.render() } ]
		updateIcon()
	}

	private func updateIcon() {
		guard let button = statusItem.button else { return }
		let state = model.battery.map { ( percent: $0.percent, charging: $0.charging( allowed: model.chargingAllowed ), ac: $0.acAttached ) }
		// Redraw only when something visible changed.
		let key = state.map { "\( $0 )" } ?? "none"
		guard key != iconKey else { return }
		iconKey = key
		if let state {
			button.image = BatteryGlyph.capsule( percent: state.percent, charging: state.charging, showsPlug: state.ac && !state.charging )
			button.setAccessibilityLabel( tr( "Battery \( state.percent ) percent", "电池 \( state.percent )%" ) )
		} else {
			let image = NSImage( systemSymbolName: "battery.100", accessibilityDescription: "BatteryCap" )
			image?.isTemplate = true
			button.image = image
		}
	}

	/// Opens the menu with its right edge on the icon's right edge, extending left like the system's menu bar items.
	/// `statusItem.menu` can only left-align, so the menu is popped up by hand.
	@objc func showMenu() {
		guard let button = statusItem.button, let frame = button.window?.frame else { return }
		let menu = menuController.menu
		menuController.render()
		// Screen coordinates, no view: inside the button the menu would take the menu bar's (dark) appearance.
		menu.appearance = NSApp.effectiveAppearance
		button.highlight( true )
		menu.popUp( positioning: nil, at: NSPoint( x: frame.maxX - menu.size.width, y: frame.minY - 4 ), in: nil )
		button.highlight( false )
	}
}
