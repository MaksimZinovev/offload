// swift-tools-version: 6.0

import Foundation
import PackageDescription

let appStoreBuild = ProcessInfo.processInfo.environment["OFFLOAD_APP_STORE"] == "1"

let package = Package(
    name: "Offload",
    platforms: [
        .macOS(.v13)
    ],
    dependencies: appStoreBuild ? [] : [
        .package(url: "https://github.com/MaksimZinovev/PhotosExport", from: "0.1.0")
    ],
    targets: [
        .target(
            name: "OffloadKit"
        ),
        .executableTarget(
            name: "Offload",
            dependencies: appStoreBuild ? ["OffloadKit"] : [
                "OffloadKit",
                .product(name: "PhotosExportCore", package: "PhotosExport")
            ],
            // The app bundle's Info.plist (see scripts/make-app.sh);
            // SwiftPM must not treat it as a resource (same as PhotosExport).
            exclude: ["Info.plist"] + (appStoreBuild ? ["MockEngine.swift", "Snapshot.swift", "SelfTest.swift"] : []),
            swiftSettings: appStoreBuild ? [.define("OFFLOAD_APP_STORE")] : []
        ),
        .testTarget(
            name: "OffloadKitTests",
            dependencies: ["OffloadKit"]
        )
    ],
    swiftLanguageModes: [.v5]
)
