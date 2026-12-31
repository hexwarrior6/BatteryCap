import Foundation
import BatteryCapCore

enum HelperInstallError: LocalizedError {
	case failed( String )
	case missingResources

	var errorDescription: String? {
		switch self {
		case .failed( let message ): return message
		case .missingResources: return tr( "The app bundle is missing its helper. Rebuild the app.", "应用包缺少 helper，请重新构建应用。" )
		}
	}
}

/// Installs and removes the root LaunchDaemon. Both run one shell script through a native admin prompt.
enum HelperInstaller {
	static let plistPath = "/Library/LaunchDaemons/\(helperLabel).plist"
	static let binaryPath = "/Library/PrivilegedHelperTools/\(helperLabel)"

	static var isInstalled: Bool { FileManager.default.fileExists( atPath: plistPath ) }

	private static var bundledHelper: String? {
		Bundle.main.executableURL?.deletingLastPathComponent().appendingPathComponent( "batterycapd" ).path
	}

	/// The app was rebuilt with a different helper than the one launchd runs.
	static var isOutdated: Bool {
		guard isInstalled, let bundled = bundledHelper else { return false }
		return !FileManager.default.contentsEqual( atPath: bundled, andPath: binaryPath )
	}

	static func install() async throws {
		guard let helperSource = bundledHelper,
		      FileManager.default.isExecutableFile( atPath: helperSource ),
		      let plistSource = Bundle.main.url( forResource: helperLabel, withExtension: "plist" )?.path else {
			throw HelperInstallError.missingResources
		}

		let script = """
		set -e
		mkdir -p /Library/PrivilegedHelperTools
		launchctl bootout system/\(helperLabel) 2>/dev/null || true
		sleep 0.5
		# Never overwrite in place: macOS kills a binary whose file changed under its cached signature.
		rm -f \(quote( binaryPath ))
		cp \(quote( helperSource )) \(quote( binaryPath ))
		chown root:wheel \(quote( binaryPath ))
		chmod 755 \(quote( binaryPath ))
		cp \(quote( plistSource )) \(quote( plistPath ))
		chown root:wheel \(quote( plistPath ))
		chmod 644 \(quote( plistPath ))
		launchctl bootstrap system \(quote( plistPath ))
		"""
		try await runAdmin( script )
	}

	static func uninstall() async throws {
		guard let helper = bundledHelper else { throw HelperInstallError.missingResources }
		// A helper that crashed never got to restore charging, so do it explicitly.
		let script = """
		launchctl bootout system/\(helperLabel) 2>/dev/null || true
		sleep 0.5
		\(quote( helper )) --restore
		rm -f \(quote( plistPath )) \(quote( binaryPath ))
		rm -rf /var/db/com.hexwarrior6.batterycap
		"""
		try await runAdmin( script )
	}

	private static func quote( _ s: String ) -> String {
		"'" + s.replacingOccurrences( of: "'", with: "'\\''" ) + "'"
	}

	/// Runs `script` as root through osascript's native "with administrator privileges" prompt.
	private static func runAdmin( _ script: String ) async throws {
		let encoded = Data( script.utf8 ).base64EncodedString()
		let apple = "do shell script \"echo \( encoded ) | base64 -D | /bin/sh\" with administrator privileges"
		try await runProcess( "/usr/bin/osascript", [ "-e", apple ] )
	}

	private static func runProcess( _ path: String, _ arguments: [ String ] ) async throws {
		try await withCheckedThrowingContinuation { ( continuation: CheckedContinuation<Void, Error> ) in
			let process = Process()
			process.executableURL = URL( fileURLWithPath: path )
			process.arguments = arguments
			let errorPipe = Pipe()
			process.standardError = errorPipe
			process.standardOutput = Pipe()
			process.terminationHandler = { proc in
				if proc.terminationStatus == 0 {
					continuation.resume()
					return
				}
				let data = errorPipe.fileHandleForReading.readDataToEndOfFile()
				let message = String( data: data, encoding: .utf8 )?.trimmingCharacters( in: .whitespacesAndNewlines ) ?? ""
				if message.contains( "-128" ) || message.lowercased().contains( "cancel" ) {
					continuation.resume( throwing: HelperInstallError.failed( tr( "Cancelled.", "已取消。" ) ) )
				} else {
					continuation.resume( throwing: HelperInstallError.failed( message.isEmpty ? "Command failed (\( proc.terminationStatus ))" : message ) )
				}
			}
			do {
				try process.run()
			} catch {
				continuation.resume( throwing: error )
			}
		}
	}
}
