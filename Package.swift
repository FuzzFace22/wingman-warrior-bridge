// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "WingmanWarriorBridge",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "WingmanWarriorBridge", targets: ["WingmanWarriorBridge"])
    ],
    targets: [
        .target(name: "WingmanProtocol"),
        .target(
            name: "VirtualHIDShim",
            path: "Sources/VirtualHIDShim",
            publicHeadersPath: "include",
            linkerSettings: [
                .linkedFramework("IOKit"),
                .linkedFramework("CoreFoundation")
            ]
        ),
        .executableTarget(
            name: "WingmanWarriorBridge",
            dependencies: ["WingmanProtocol", "VirtualHIDShim"]
        ),
        .testTarget(
            name: "WingmanWarriorBridgeTests",
            dependencies: ["WingmanProtocol"]
        )
    ]
)
