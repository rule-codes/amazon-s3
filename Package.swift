// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "amazon-s3",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Amazon S3", targets: ["Amazon S3"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/amazon", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/amazon-signature", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-4648", branch: "main"),
    ],
    targets: [
        .target(
            name: "Amazon S3",
            dependencies: [
                .product(name: "Amazon", package: "amazon"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Amazon Signature", package: "amazon-signature"),
                .product(name: "IETF RFC 4648", package: "ietf-rfc-4648"),
            ]
        ),
        .testTarget(
            name: "Amazon S3 Tests",
            dependencies: [
                .target(name: "Amazon S3"),
                .product(name: "Amazon Signature", package: "amazon-signature"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
