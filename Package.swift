// swift-tools-version: 5.9
import PackageDescription

let package = Package(
	name: "BatteryCap",
	platforms: [ .macOS( .v14 ) ],
	products: [
		.library( name: "BatteryCapCore", targets: [ "BatteryCapCore" ] ),
		.executable( name: "BatteryCap", targets: [ "BatteryCapApp" ] ),
		.executable( name: "batterycapd", targets: [ "BatteryCapHelper" ] ),
	],
	targets: [
		.target( name: "BatteryCapCore" ),
		.executableTarget( name: "BatteryCapHelper", dependencies: [ "BatteryCapCore" ] ),
		.executableTarget( name: "BatteryCapApp", dependencies: [ "BatteryCapCore" ] ),
		.testTarget( name: "BatteryCapCoreTests", dependencies: [ "BatteryCapCore" ] ),
	]
)
