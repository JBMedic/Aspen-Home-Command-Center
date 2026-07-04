// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "WeatherStudioNative",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "WeatherStudioNative", targets: ["WeatherStudioNative"])
    ],
    targets: [
        .executableTarget(name: "WeatherStudioNative")
    ]
)
