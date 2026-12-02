// swift-tools-version: 5.9

// This package is an iPad app project for Swift Playgrounds.
// Open the enclosing `Arcsmith.swiftpm` folder in Swift Playgrounds on iPad,
// or run it in Xcode. The same sources are compiled by the unsigned-IPA
// GitHub Actions workflow through XcodeGen.

import PackageDescription
import AppleProductTypes

let package = Package(
    name: "Arcsmith",
    defaultLocalization: "en",
    platforms: [
        .iOS("17.0")
    ],
    products: [
        .iOSApplication(
            name: "Arcsmith",
            targets: ["Arcsmith"],
            bundleIdentifier: "com.goodcode1024.arcsmith",
            teamIdentifier: "",
            displayVersion: "1.0",
            bundleVersion: "1",
            appIcon: .asset("AppIcon"),
            accentColor: .asset("AccentColor"),
            supportedDeviceFamilies: [
                .pad
            ],
            supportedInterfaceOrientations: [
                .portrait,
                .landscapeLeft,
                .landscapeRight,
                .portraitUpsideDown(.when(deviceFamilies: [.pad]))
            ],
            appCategory: .graphicsDesign,
            additionalInfoPlistContentFilePath: "AppPlaygroundInfo.plist"
        )
    ],
    targets: [
        .executableTarget(
            name: "Arcsmith",
            path: "Sources/Arcsmith",
            resources: [
                .process("Assets.xcassets")
            ]
        )
    ]
)
