// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Wakemify",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "Wakemify",
            targets: ["Wakemify"]
        )
    ],
    targets: [
        .executableTarget(
            name: "Wakemify",
            path: "Sources/Wakemify",
            linkerSettings: [
                .linkedFramework("IOKit"),
                .linkedFramework("CoreFoundation"),
                .linkedFramework("ServiceManagement")
            ]
        )
    ]
)
