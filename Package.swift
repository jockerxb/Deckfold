// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Deckfold",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "DeckfoldCore", linkerSettings: [.linkedLibrary("sqlite3")]),
        .target(name: "DeckfoldUI", dependencies: ["DeckfoldCore"]),
        .executableTarget(name: "Deckfold", dependencies: ["DeckfoldUI"]),
        // Command Line Tools 不带 XCTest，所以自检做成可执行程序：swift run DeckfoldCheck
        .executableTarget(name: "DeckfoldCheck", dependencies: ["DeckfoldCore", "DeckfoldUI"]),
    ]
)
