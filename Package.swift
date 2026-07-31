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
    targets: [
        .target(name: "MeiniuTodoCore"),
        .executableTarget(
            name: "MeiniuTodo",
            dependencies: ["MeiniuTodoCore"]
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
