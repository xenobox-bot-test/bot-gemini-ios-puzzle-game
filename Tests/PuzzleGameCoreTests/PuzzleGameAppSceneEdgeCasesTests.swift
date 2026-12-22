import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameAppSceneEdgeCasesTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    private final class EmptySearchPathFileManager: FileManager {
        override func urls(
            for directory: FileManager.SearchPathDirectory,
            in domainMask: FileManager.SearchPathDomainMask
        ) -> [URL] {
            []
        }
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testFileBackedAppPersistsSettingsAndDailyStatsAcrossRestart() {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("app-scene-edge-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fixedDate = Date(timeIntervalSince1970: 1_766_361_600)
        let seed = DailyChallengeSeed(date: fixedDate)

        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 101)
        )
        let firstApp = PuzzleGameApp(assembly: firstAssembly, dailyReferenceDate: fixedDate)
        firstApp.assembly.settingsViewModel.send(.selectTheme(.highContrast))
        firstApp.assembly.dailyStatsController.recordCompletion(for: seed, score: 1024, highestTile: 128)
        XCTAssertNil(firstApp.assembly.settingsViewModel.lastSaveError)

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 202)
        )
        let secondApp = PuzzleGameApp(assembly: secondAssembly, dailyReferenceDate: fixedDate)
        secondApp.assembly.gameViewModel.refreshDailyBadgeSummary(asOf: seed)
        let reloadedScreen = secondApp.makeScene().makeRootScreen()

        XCTAssertEqual(reloadedScreen.activePalette, .forTheme(.highContrast))
        XCTAssertEqual(reloadedScreen.resolvedDailyBadgeSummary?.activeStreak, 1)
        XCTAssertEqual(reloadedScreen.resolvedDailyBadgeSummary?.highestDailyScore, 1024)
        XCTAssertEqual(reloadedScreen.resolvedDailyBadgeSummary?.isCompletedToday, true)
        _ = secondApp.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testDefaultInitializerCreatesUsableSceneAndSharesAssembly() {
        let app = PuzzleGameApp()
        let scene = app.makeScene()
        let screen = scene.makeRootScreen()

        XCTAssertTrue(scene.assembly === app.assembly)
        XCTAssertEqual(screen.dailyChallengeButtonAccessibilityLabel, "Start Daily Challenge")
        XCTAssertEqual(screen.settingsButtonAccessibilityLabel, "Open Settings")
        _ = scene.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testDefaultStorageDirectoryFallsBackToTemporaryDirectoryWhenApplicationSupportUnavailable() {
        let emptyFileManager = EmptySearchPathFileManager()
        let fallbackURL = PuzzleGameApp.defaultStorageDirectoryURL(fileManager: emptyFileManager)
        let expectedURL = emptyFileManager.temporaryDirectory.appendingPathComponent("PuzzleGame", isDirectory: true)

        XCTAssertEqual(fallbackURL.standardizedFileURL.path, expectedURL.standardizedFileURL.path)
    }
    #endif
}
