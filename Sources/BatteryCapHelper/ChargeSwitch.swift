import Foundation
import IOKit

/// The SMC key "CHTE" on Apple Silicon: all zero lets the battery charge, 1 stops it. Writing needs root.
struct ChargeSwitch {
	private static let key = "CHTE".utf8.reduce( UInt32( 0 ) ) { $0 << 8 | UInt32( $1 ) }
	// Offsets into the 80-byte parameter block the AppleSMC user client takes.
	private enum Field { static let key = 0, size = 28, result = 40, command = 42, data = 48, length = 80 }
	private enum Command: UInt8 { case read = 5, write = 6, keyInfo = 9 }

	private var connection: io_connect_t = 0

	/// Nil when this Mac has no such key.
	init?() {
		let service = IOServiceGetMatchingService( kIOMainPortDefault, IOServiceMatching( "AppleSMC" ) )
		guard service != 0 else { return nil }
		defer { IOObjectRelease( service ) }
		guard IOServiceOpen( service, mach_task_self_, 0, &connection ) == kIOReturnSuccess,
		      let info = call( .keyInfo ), info.load( Field.size ) == 4 else { return nil }
	}

	var isOn: Bool? {
		call( .read ).map { $0.load( Field.data ) == 0 }
	}

	/// Writes and reads back.
	func set( _ on: Bool ) -> Bool {
		call( .write, value: on ? 0 : 1 ) != nil && isOn == on
	}

	private func call( _ command: Command, value: UInt32 = 0 ) -> [ UInt8 ]? {
		var input = [ UInt8 ]( repeating: 0, count: Field.length )
		var output = input
		input.store( Self.key, at: Field.key )
		input.store( 4, at: Field.size )
		input.store( value, at: Field.data )
		input[ Field.command ] = command.rawValue
		var size = Field.length
		let result = IOConnectCallStructMethod( connection, 2, input, Field.length, &output, &size )
		return result == kIOReturnSuccess && output[ Field.result ] == 0 ? output : nil
	}
}

private extension [ UInt8 ] {
	mutating func store( _ value: UInt32, at offset: Int ) {
		withUnsafeMutableBytes { $0.storeBytes( of: value, toByteOffset: offset, as: UInt32.self ) }
	}
	func load( _ offset: Int ) -> UInt32 {
		withUnsafeBytes { $0.load( fromByteOffset: offset, as: UInt32.self ) }
	}
}
