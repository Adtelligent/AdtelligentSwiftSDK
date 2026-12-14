// swift-tools-version: 5.10
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "AdtelligentSwiftSDK",
    products: [
        .library(
            name: "AdtelligentSwiftSDK",
            targets: ["AdtelligentSwiftSDK"]
        ),
    ],
    targets: [
        .binaryTarget(
            name: "AdtelligentSwiftSDK",
            url: "https://github.com/Adtelligent/AdtelligentSwiftSDK/releases/download/0.7.0/AdtelligentSwiftSDK.xcframework.zip",
            checksum: "c6988b61827e29eb9db9a6dd6e1a1e4d5bbddf8c080f47e05d64f0162988b012"
        ),
    ]
)
