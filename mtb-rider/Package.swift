// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "MTBRiderDependencies",
    platforms: [
        .iOS(.v15),
        .watchOS(.v8)
    ],
    dependencies: [
        .package(url: "https://github.com/stephencelis/SQLite.swift.git", from: "0.14.1"),
        .package(url: "https://github.com/supabase/supabase-swift.git", from: "2.0.0"),
    ],
    targets: [
        .target(
            name: "MTBRiderDependencies",
            dependencies: [
                .product(name: "SQLite", package: "SQLite.swift"),
                .product(name: "Supabase", package: "supabase-swift"),
            ]
        )
    ]
)