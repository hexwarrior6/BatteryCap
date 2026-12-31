import AppKit
import ServiceManagement
import BatteryCapCore

/// The battery as the app reads it itself, the last status the helper sent, and the actions the menu can take.
/// Reading needs no privileges, so the menu bar never depends on the helper to show the level.
@MainActor
final class AppModel {

	enum Helper { case checking, ready, missing, unreachable }

	private( set ) var battery = Battery.read()
	private( set ) var status: Status?
	/// Last known position of the charge switch, kept while the helper is briefly away.
	private( set ) var chargingAllowed: Bool?
	private( set ) var helper = Helper.checking
	private( set ) var error: String?
	private( set ) var busy = false
	var onChange: [ () -> Void ] = []

	private var connection: NSXPCConnection?
	private var failures = 0
	private var connectionID = 0
	private( set ) var helperOutdated = HelperInstaller.isOutdated

	func start() {
		Battery.observe { [ weak self ] in self?.refresh() }
		let timer = Timer( timeInterval: 30, repeats: true ) { [ weak self ] _ in
			MainActor.assumeIsolated { self?.refresh() }
		}
		RunLoop.main.add( timer, forMode: .common )
		NSWorkspace.shared.notificationCenter.addObserver( forName: NSWorkspace.didWakeNotification, object: nil, queue: .main ) { [ weak self ] _ in
			MainActor.assumeIsolated { self?.refresh() }
		}
		refresh()
	}

	func refresh() {
		battery = Battery.read()
		changed()
		call( nil )
	}

	func send( _ command: Command ) {
		error = nil
		call( command )
	}

	private func call( _ command: Command? ) {
		if connection == nil {
			let new = NSXPCConnection( machServiceName: helperLabel, options: .privileged )
			new.remoteObjectInterface = NSXPCInterface( with: HelperProtocol.self )
			connectionID += 1
			let id = connectionID
			new.invalidationHandler = { [ weak self ] in
				// A late callback from a replaced connection must not drop its successor.
				DispatchQueue.main.async { MainActor.assumeIsolated { if self?.connectionID == id { self?.connection = nil } } }
			}
			new.resume()
			connection = new
		}
		let finish: @Sendable ( Status? ) -> Void = { [ weak self ] status in
			DispatchQueue.main.async { MainActor.assumeIsolated { self?.received( status ) } }
		}
		let proxy = connection?.remoteObjectProxyWithErrorHandler { _ in finish( nil ) } as? HelperProtocol
		proxy?.perform( command.flatMap { try? JSONEncoder().encode( $0 ) } ) { data in
			finish( data.flatMap { try? JSONDecoder().decode( Status.self, from: $0 ) } )
		}
	}

	private func received( _ new: Status? ) {
		if let new {
			// `error` stays until the next action: a poll succeeding says nothing about a failed install.
			( status, helper ) = ( new, .ready )
			chargingAllowed = new.chargingAllowed
			failures = 0
		} else if HelperInstaller.isInstalled, failures < 3 {
			// The helper is restarting, during an update for example: keep what is shown and ask again shortly.
			failures += 1
			DispatchQueue.main.asyncAfter( deadline: .now() + 2 ) { [ weak self ] in
				MainActor.assumeIsolated { self?.refresh() }
			}
		} else {
			status = nil
			helper = HelperInstaller.isInstalled ? .unreachable : .missing
			// Removing or stopping the helper restores charging, so an old "off" no longer holds.
			chargingAllowed = nil
		}
		changed()
	}

	private func changed() { onChange.forEach { $0() } }

	// MARK: Helper and login item

	func installHelper() {
		manageHelper { try await HelperInstaller.install() }
	}

	func removeHelper() {
		manageHelper { try await HelperInstaller.uninstall() }
	}

	private func manageHelper( _ work: @escaping () async throws -> Void ) {
		guard !busy else { return }
		busy = true
		error = nil
		changed()
		Task {
			do {
				try await work()
				try? await Task.sleep( for: .seconds( 1 ) )
			} catch {
				self.error = error.localizedDescription
			}
			busy = false
			helperOutdated = HelperInstaller.isOutdated
			connection?.invalidate()
			connection = nil
			refresh()
		}
	}

	var launchesAtLogin: Bool { SMAppService.mainApp.status == .enabled }

	func toggleLaunchAtLogin() {
		error = nil
		do {
			if launchesAtLogin { try SMAppService.mainApp.unregister() } else { try SMAppService.mainApp.register() }
		} catch {
			self.error = error.localizedDescription
		}
		changed()
	}
}
