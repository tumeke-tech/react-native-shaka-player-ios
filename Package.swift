// swift-tools-version: 6.0

import PackageDescription

// Used by React Native's Swift Package Manager setup (`npx react-native spm`, React Native 0.88+).
// CocoaPods uses RNShakaPlayer.podspec: keep both in sync when adding or moving native sources.
//
// The package can only be built inside a React Native app. spm/autolinking-plugin.js downloads
// the Shaka Player Embedded frameworks into apple/ and links this package into
// <ios>/build/generated/autolinking/plugin-libs/RNShakaPlayer. The paths below are relative to that link.

let reactProducts: [Target.Dependency] = [
    .product(name: "ReactHeaders", package: "ReactNative"),
    .product(name: "ReactNativeHeaders", package: "ReactNative"),
    .product(name: "ReactNativeDependenciesHeaders", package: "ReactNative"),
    // Codegen output for RNShakaPlayerSpec (react/renderer/components/RNShakaPlayerSpec/*)
    .product(name: "ReactAppHeaders", package: "React-GeneratedCode"),
]

let package = Package(
    // Must match `swiftpmConfig.name` in package.json
    name: "RNShakaPlayer",
    platforms: [.iOS("15.1")],
    products: [
        .library(name: "RNShakaPlayer", targets: ["RNShakaPlayer"]),
    ],
    dependencies: [
        .package(name: "ReactNative", path: "../../../../xcframeworks"),
        .package(name: "React-GeneratedCode", path: "../../../ios"),
    ],
    targets: [
        // Dynamic frameworks, built by scripts/install_shaka_framework.rb.
        // ShakaPlayerEmbedded links ShakaPlayerEmbedded.FFmpeg, so both are embedded in the app.
        .binaryTarget(name: "ShakaPlayerEmbedded", path: "apple/ShakaPlayerEmbedded.xcframework"),
        .binaryTarget(name: "ShakaPlayerEmbeddedFFmpeg", path: "apple/ShakaPlayerEmbedded.FFmpeg.xcframework"),
        .target(
            name: "RNShakaPlayer",
            dependencies: ["ShakaPlayerEmbedded", "ShakaPlayerEmbeddedFFmpeg"] + reactProducts,
            path: "ios",
            publicHeadersPath: ".",
            cxxSettings: [
                // CocoaPods' install_modules_dependencies adds it; RNShakaPlayerView.mm is new-arch only
                .define("RCT_NEW_ARCH_ENABLED", to: "1"),
                // Same NDEBUG state as the prebuilt React.framework, or the Fabric C++ ABI differs
                .define("DEBUG", .when(configuration: .debug)),
                .define("NDEBUG", .when(configuration: .release)),
            ],
            linkerSettings: [
                .linkedFramework("AVFoundation"),
                .linkedFramework("AVKit"),
                .linkedFramework("UIKit"),
            ]
        ),
    ],
    cxxLanguageStandard: .cxx20
)
