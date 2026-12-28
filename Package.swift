// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "YubiGo",
    platforms: [.macOS(.v14)],
    targets: [
        .target(
            name: "YubiGoCore",
            resources: [.process("Resources")],
            linkerSettings: [
                .linkedFramework("Cocoa"),
                .linkedFramework("CoreAudio"),
                .linkedFramework("CoreWLAN"),
                .linkedFramework("CoreBluetooth"),
                .linkedFramework("CoreMIDI"),
                .linkedFramework("CoreServices"),
                .linkedFramework("GameController"),
                .linkedFramework("IOBluetooth"),
                .linkedFramework("IOKit"),
                .linkedFramework("JavaScriptCore"),
                .linkedLibrary("sqlite3"),
            ]
        ),
        .executableTarget(
            name: "YubiGoApp",
            dependencies: ["YubiGoCore"],
            exclude: ["Info.plist", "YubiGo.entitlements"],
            linkerSettings: [
                .linkedFramework("Cocoa"),
            ]
        ),
        .testTarget(
            name: "YubiGoTests",
            dependencies: ["YubiGoCore"]
        ),
    ]
)
