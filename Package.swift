// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "AppDeck",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "AppDeckCore", linkerSettings: [.linkedLibrary("sqlite3")]),
        .target(name: "AppDeckUI", dependencies: ["AppDeckCore"]),
        .executableTarget(name: "AppDeck", dependencies: ["AppDeckUI"]),
        // Command Line Tools 不带 XCTest，所以自检做成可执行程序：swift run AppDeckCheck
        .executableTarget(name: "AppDeckCheck", dependencies: ["AppDeckCore", "AppDeckUI"]),
    ]
)
