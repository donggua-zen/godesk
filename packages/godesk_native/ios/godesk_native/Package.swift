// swift-tools-version: 5.9
// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "godesk_native",
    platforms: [
        .iOS("15.0")
    ],
    products: [
        .library(name: "godesk-native", targets: ["godesk_native"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .binaryTarget(
            name: "GoDeskViewerCore",
            path: "GoDeskViewerCore.xcframework"
        ),
        .target(
            name: "godesk_native",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
                "GoDeskViewerCore",
            ],
            linkerSettings: [
                .linkedFramework("AudioToolbox"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("AVKit"),
                .linkedFramework("CoreMedia"),
                .linkedFramework("CoreVideo"),
                .linkedFramework("Security"),
                .linkedFramework("VideoToolbox"),
                .linkedLibrary("resolv"),
            ]
        )
    ]
)
