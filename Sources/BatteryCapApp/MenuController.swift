import AppKit
import BatteryCapCore

/// The status item's menu, laid out like a standard utility menu: a header with the main switch, the limit slider,
/// then native items. Submenus are one level deep. Only the header and the slider are custom views.
@MainActor
final class MenuController: NSObject, NSMenuDelegate {

	let menu = NSMenu()
	private let model: AppModel

	private static let width: CGFloat = 300
	/// Title inset of a native menu item.
	private static let inset: CGFloat = 14
	/// The slider's stops. Turning the header switch off is "no limit", so 100 is not one of them.
	private static let stops = Array( stride( from: Policy.limits.lowerBound, through: Policy.limits.upperBound, by: 10 ) )
	private static let times = [ 7, 9, 12, 22 ]

	private let headerItem = NSMenuItem()
	private let subtitle = NSTextField( labelWithString: "" )
	private let limitSwitch = NSSwitch()

	private let sliderItem = NSMenuItem()
	private let limitValue = NSTextField( labelWithString: "" )
	private let slider = NSSlider()

	private let noticeItem = NSMenuItem()
	private let helperItem = NSMenuItem()
	private let chargeItem = NSMenuItem()
	private let scheduleItem = NSMenuItem()
	private let settingsItem = NSMenuItem()
	private let loginItem = NSMenuItem()
	private let removeItem = NSMenuItem()
	private let controlsSeparator = NSMenuItem.separator()

	private let scheduleOffItem = NSMenuItem()
	private var weekdayItems: [ NSMenuItem ] = []
	private var timeItems: [ NSMenuItem ] = []
	private let customTimeItem = NSMenuItem()

	init( model: AppModel ) {
		self.model = model
		super.init()
		build()
		menu.delegate = self
	}

	// MARK: Layout

	private func build() {
		menu.autoenablesItems = false
		menu.minimumWidth = Self.width
		menu.showsStateColumn = false

		headerItem.view = headerView()
		sliderItem.view = sliderView()
		noticeItem.isEnabled = false
		set( helperItem, "", #selector( installHelper ) )
		set( chargeItem, "", #selector( chargeTapped ) )
		scheduleItem.submenu = scheduleMenu()
		settingsItem.title = tr( "Settings", "设置" )
		settingsItem.submenu = settingsMenu()

		let system = NSMenuItem()
		set( system, tr( "Battery Settings…", "电池设置…" ), #selector( openBatterySettings ) )
		let quit = NSMenuItem( title: tr( "Quit BatteryCap", "退出 BatteryCap" ), action: #selector( quitApp ), keyEquivalent: "q" )
		quit.target = self

		for item in [ headerItem, noticeItem, .separator(),
		              sliderItem, helperItem, .separator(),
		              chargeItem, scheduleItem, controlsSeparator,
		              settingsItem, system, .separator(),
		              quit ] {
			menu.addItem( item )
		}
	}

	private func headerView() -> NSView {
		let view = NSView( frame: NSRect( x: 0, y: 0, width: Self.width, height: 40 ) )
		let title = NSTextField( labelWithString: tr( "Charge Limit", "充电上限" ) )
		title.font = .systemFont( ofSize: NSFont.systemFontSize, weight: .semibold )
		title.frame = NSRect( x: Self.inset - 2, y: 20, width: 200, height: 17 )
		subtitle.font = .systemFont( ofSize: NSFont.smallSystemFontSize )
		subtitle.textColor = .secondaryLabelColor
		subtitle.lineBreakMode = .byTruncatingTail
		subtitle.frame = NSRect( x: Self.inset - 2, y: 4, width: 224, height: 15 )
		limitSwitch.target = self
		limitSwitch.action = #selector( limitSwitchChanged )
		limitSwitch.setAccessibilityLabel( tr( "Charge limit", "充电上限" ) )
		limitSwitch.sizeToFit()
		limitSwitch.setFrameOrigin( NSPoint( x: Self.width - Self.inset - limitSwitch.frame.width, y: ( 40 - limitSwitch.frame.height ) / 2 ) )
		[ title, subtitle, limitSwitch ].forEach( view.addSubview )
		return view
	}

	private func sliderView() -> NSView {
		let view = NSView( frame: NSRect( x: 0, y: 0, width: Self.width, height: 44 ) )
		let title = NSTextField( labelWithString: tr( "Stop charging at", "停止充电于" ) )
		title.font = .menuFont( ofSize: 0 )
		title.frame = NSRect( x: Self.inset - 2, y: 24, width: 180, height: 17 )
		limitValue.font = .monospacedDigitSystemFont( ofSize: NSFont.systemFontSize, weight: .regular )
		limitValue.textColor = .secondaryLabelColor
		limitValue.alignment = .right
		limitValue.frame = NSRect( x: Self.width - Self.inset - 58, y: 24, width: 60, height: 17 )

		slider.minValue = Double( Self.stops.first! )
		slider.maxValue = Double( Self.stops.last! )
		slider.numberOfTickMarks = Self.stops.count
		slider.allowsTickMarkValuesOnly = true
		slider.isContinuous = true
		slider.controlSize = .small
		slider.target = self
		slider.action = #selector( sliderChanged )
		slider.setAccessibilityLabel( tr( "Charge limit", "充电上限" ) )
		slider.frame = NSRect( x: Self.inset - 2, y: 3, width: Self.width - 2 * Self.inset + 4, height: 20 )
		[ title, limitValue, slider ].forEach( view.addSubview )
		return view
	}

	private func scheduleMenu() -> NSMenu {
		let submenu = NSMenu()
		submenu.autoenablesItems = false
		set( scheduleOffItem, tr( "Off", "关闭" ), #selector( scheduleOff ) )
		submenu.addItem( scheduleOffItem )

		submenu.addItem( .separator() )
		submenu.addItem( .sectionHeader( title: tr( "Day", "星期" ) ) )
		// Monday first; `tag` is the Calendar weekday (1 = Sunday).
		let symbols = weekdayNames
		for weekday in [ 2, 3, 4, 5, 6, 7, 1 ] {
			let item = NSMenuItem()
			set( item, symbols[ weekday - 1 ], #selector( pickWeekday( _: ) ) )
			item.tag = weekday
			weekdayItems.append( item )
			submenu.addItem( item )
		}

		submenu.addItem( .separator() )
		submenu.addItem( .sectionHeader( title: tr( "Time", "时间" ) ) )
		for hour in Self.times {
			let item = NSMenuItem()
			set( item, String( format: "%02d:00", hour ), #selector( pickTime( _: ) ) )
			item.tag = hour
			timeItems.append( item )
			submenu.addItem( item )
		}
		set( customTimeItem, "", #selector( editTime ) )
		submenu.addItem( customTimeItem )
		return submenu
	}

	private func settingsMenu() -> NSMenu {
		let submenu = NSMenu()
		submenu.autoenablesItems = false
		set( loginItem, tr( "Launch at Login", "开机启动" ), #selector( toggleLogin ) )
		submenu.addItem( loginItem )
		set( removeItem, tr( "Remove Helper…", "移除 Helper…" ), #selector( confirmRemoveHelper ) )
		submenu.addItem( removeItem )
		return submenu
	}

	private func set( _ item: NSMenuItem, _ title: String, _ action: Selector ) {
		item.title = title
		item.target = self
		item.action = action
	}

	// MARK: Rendering

	func menuNeedsUpdate( _ menu: NSMenu ) {
		loginItem.state = model.launchesAtLogin ? .on : .off
		model.refresh()
		render()
	}

	func render() {
		let s = model.status
		let policy = s?.policy ?? Policy()
		let ready = s != nil
		let canControl = s?.chargingAllowed != nil

		if let s {
			subtitle.stringValue = summary( s )
		} else {
			switch model.helper {
			case .missing: subtitle.stringValue = tr( "Helper not installed", "尚未安装 Helper" )
			case .unreachable: subtitle.stringValue = tr( "Helper not responding", "Helper 无响应" )
			default: subtitle.stringValue = tr( "Checking helper…", "正在检查 Helper…" )
			}
		}

		let notice = model.error ?? ( s?.controlFailed == true ? tr( "Couldn't switch charging", "无法切换充电状态" ) : nil )
		noticeItem.isHidden = notice == nil
		noticeItem.title = notice.map { $0.count > 40 ? String( $0.prefix( 39 ) ) + "…" : $0 } ?? ""
		noticeItem.toolTip = notice

		for item in [ sliderItem, chargeItem, scheduleItem, controlsSeparator ] { item.isHidden = !ready }
		helperItem.isHidden = ready ? !model.helperOutdated : model.helper == .checking
		helperItem.isEnabled = !model.busy
		helperItem.title = ready ? tr( "Update Helper…", "更新 Helper…" ) : model.helper == .unreachable ? tr( "Reinstall Helper…", "重新安装 Helper…" ) : tr( "Install Helper…", "安装 Helper…" )

		limitSwitch.state = ready && policy.limitOn ? .on : .off
		limitSwitch.isEnabled = canControl
		slider.isEnabled = canControl && policy.limitOn
		// A status arriving mid-drag must not pull the knob back.
		if NSEvent.pressedMouseButtons & 1 == 0 {
			slider.doubleValue = Double( policy.limit )
			showLimit( policy.limitOn ? policy.limit : nil )
		}

		let full = policy.full != nil
		chargeItem.title = full ? tr( "Stop Charging to 100%", "停止充满" ) : tr( "Charge to 100% Now", "立即充满到 100%" )
		// With the limit off the battery charges to 100% anyway.
		chargeItem.isEnabled = canControl && policy.limitOn && ( full || ( s?.percent ?? 100 ) < 100 )

		let schedule = policy.schedule
		let time = String( format: "%02d:%02d", schedule.hour, schedule.minute )
		scheduleItem.title = tr( "Weekly Full Charge: ", "每周充满：" ) + ( schedule.on ? "\( weekdayNames[ schedule.weekday - 1 ] ) \( time )" : tr( "Off", "关闭" ) )
		scheduleItem.isEnabled = canControl
		scheduleOffItem.state = schedule.on ? .off : .on
		for item in weekdayItems { item.state = schedule.on && item.tag == schedule.weekday ? .on : .off }
		let preset = schedule.minute == 0 && Self.times.contains( schedule.hour )
		for item in timeItems { item.state = preset && item.tag == schedule.hour ? .on : .off }
		customTimeItem.title = preset ? tr( "Other…", "其他时间…" ) : tr( "Other (\( time ))…", "其他时间（\( time )）…" )
		customTimeItem.state = preset ? .off : .on

		removeItem.isHidden = model.helper == .missing
	}

	private func showLimit( _ limit: Int? ) {
		limitValue.stringValue = limit.map { "\( $0 )%" } ?? tr( "No limit", "不限" )
	}

	// MARK: Actions

	@objc private func limitSwitchChanged() {
		model.send( .setLimit( on: limitSwitch.state == .on, value: model.status?.policy.limit ?? Policy.defaultLimit ) )
	}

	/// The number follows the drag; the value is sent once, on release, so passing over stops has no effect.
	@objc private func sliderChanged() {
		let value = Int( slider.doubleValue.rounded() )
		showLimit( value )
		if let type = NSApp.currentEvent?.type, type == .leftMouseDown || type == .leftMouseDragged { return }
		model.send( .setLimit( on: true, value: value ) )
	}

	@objc private func chargeTapped() {
		model.send( model.status?.policy.full == nil ? .chargeToFull : .stopFullCharge )
	}

	@objc private func scheduleOff() {
		changeSchedule { $0.on = false }
	}

	@objc private func pickWeekday( _ item: NSMenuItem ) {
		changeSchedule { $0.on = true; $0.weekday = item.tag }
	}

	@objc private func pickTime( _ item: NSMenuItem ) {
		changeSchedule { $0.on = true; $0.hour = item.tag; $0.minute = 0 }
	}

	private func changeSchedule( _ change: ( inout Schedule ) -> Void ) {
		guard var schedule = model.status?.policy.schedule else { return }
		change( &schedule )
		model.send( .setSchedule( schedule ) )
	}

	@objc private func editTime() {
		let current = model.status?.policy.schedule ?? Schedule()
		let picker = NSDatePicker()
		picker.datePickerStyle = .textFieldAndStepper
		picker.datePickerElements = .hourMinute
		picker.locale = uiLocale
		picker.dateValue = Calendar.current.date( from: DateComponents( hour: current.hour, minute: current.minute ) ) ?? Date()
		picker.sizeToFit()

		let alert = NSAlert()
		alert.messageText = tr( "Weekly full charge time", "每周充满的时间" )
		alert.accessoryView = picker
		alert.addButton( withTitle: tr( "OK", "好" ) )
		alert.addButton( withTitle: tr( "Cancel", "取消" ) )
		NSApp.activate( ignoringOtherApps: true )
		guard alert.runModal() == .alertFirstButtonReturn else { return }
		let time = Calendar.current.dateComponents( [ .hour, .minute ], from: picker.dateValue )
		changeSchedule { $0.on = true; $0.hour = time.hour ?? $0.hour; $0.minute = time.minute ?? $0.minute }
	}

	@objc private func toggleLogin() {
		model.toggleLaunchAtLogin()
		loginItem.state = model.launchesAtLogin ? .on : .off
	}

	@objc private func installHelper() { model.installHelper() }

	@objc private func openBatterySettings() {
		guard let url = URL( string: "x-apple.systempreferences:com.apple.Battery-Settings.extension" ) else { return }
		NSWorkspace.shared.open( url )
	}

	@objc private func confirmRemoveHelper() {
		let alert = NSAlert()
		alert.messageText = tr( "Remove the helper?", "移除 Helper？" )
		alert.informativeText = tr( "Charging returns to normal and the helper is removed.", "充电会恢复正常，并移除后台 helper。" )
		alert.addButton( withTitle: tr( "Remove Helper", "移除 Helper" ) )
		alert.addButton( withTitle: tr( "Cancel", "取消" ) )
		NSApp.activate( ignoringOtherApps: true )
		if alert.runModal() == .alertFirstButtonReturn { model.removeHelper() }
	}

	@objc private func quitApp() {
		NSApplication.shared.terminate( nil )
	}
}
