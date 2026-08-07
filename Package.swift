// swift-tools-version: 5.10

import PackageDescription

let package = Package(
    name: "MeiniuTodo",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "MeiniuTodo", targets: ["MeiniuTodo"]),
        .library(name: "MeiniuTodoCore", targets: ["MeiniuTodoCore"])
    ],
    dependencies: [
        .package(path: "Vendor/BorderBeamKit")
    ],
    targets: [
        .target(name: "MeiniuTodoCore"),
        .executableTarget(
            name: "MeiniuTodo",
            dependencies: [
                "MeiniuTodoCore",
                .product(name: "BorderBeamKit", package: "BorderBeamKit")
            ],
            resources: [
                .copy("Resources/ThinkingOrbsDemo")
            ]
        ),
        .testTarget(
            name: "MeiniuTodoCoreTests",
            dependencies: ["MeiniuTodoCore"]
        ),
        .testTarget(
            name: "MeiniuTodoTests",
            dependencies: ["MeiniuTodo"]
        )
    ]
)
