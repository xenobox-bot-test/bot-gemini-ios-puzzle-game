import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameAppSceneTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testAppSceneCreatesRootScreenSharingAssemblyState() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 42))
        let fixedDate = Date(timeIntervalSince1970: 1_766_361_600)
        let scene = PuzzleGameAppScene(assembly: assembly, dailyReferenceDate: fixedDate)
        let screen = scene.makeRootScreen()

        XCTAssertEqual(screen.activePalette, .forTheme(.classic))
        XCTAssertEqual(screen.dailyChallengeButtonAccessibilityLabel, "Start Daily Challenge")
        XCTAssertEqual(screen.settingsButtonAccessibilityLabel, "Open Settings")
        _ = scene.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testPuzzleGameAppUsesInjectedAssemblyAndBuildsScene() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 7))
        let fixedDate = Date(timeIntervalSince1970: 1_766_361_600)
        let app = PuzzleGameApp(assembly: assembly, dailyReferenceDate: fixedDate)
        let scene = app.makeScene()

        XCTAssertTrue(scene.assembly === assembly)
        XCTAssertEqual(scene.dailyReferenceDate, fixedDate)

        assembly.settingsViewModel.send(.selectTheme(.dark))
        let screen = scene.makeRootScreen()
        XCTAssertEqual(screen.activePalette, .forTheme(.dark))
        _ = app.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testDefaultStorageDirectoryURLTargetsPuzzleGameFolder() {
        let directoryURL = PuzzleGameApp.defaultStorageDirectoryURL()
        XCTAssertEqual(directoryURL.lastPathComponent, "PuzzleGame")
    }
    #endif
}
