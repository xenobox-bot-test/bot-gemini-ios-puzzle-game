import XCTest
@testable import PuzzleGameCore

final class GameOverSummaryStylePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testGameOverSummaryStylePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            gameOverSummaryStylePresetStore: InMemoryGameOverSummaryStylePresetStore(),
            generator: SeededGenerator(seed: 10145)
        )
        XCTAssertEqual(assembly.gameOverSummaryStylePresetSnapshot, GameOverSummaryStylePresetSnapshot())

        XCTAssertTrue(assembly.selectGameOverSummaryStyle(.detailed))
        XCTAssertEqual(assembly.gameOverSummaryStylePresetSnapshot?.style, .detailed)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.gameOverSummaryStylePresetSnapshot)
        XCTAssertNil(rootView.gameOverSummaryStylePresetError)
        _ = rootView.body

        rootView.onSelectGameOverSummaryStyle?(.shareReady)
        XCTAssertEqual(assembly.gameOverSummaryStylePresetSnapshot?.style, .shareReady)

        rootView.onToggleGameOverSummaryBoostHighContrast?()
        XCTAssertFalse(assembly.gameOverSummaryStylePresetSnapshot?.boostHighContrast ?? true)

        rootView.onToggleGameOverSummaryIncludeShareBadge?()
        XCTAssertTrue(assembly.gameOverSummaryStylePresetSnapshot?.includeShareBadge ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.gameOverSummaryStylePresetSnapshot, GameOverSummaryStylePresetSnapshot())
        XCTAssertNil(assembly.lastGameOverSummaryStylePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("GameOverSummaryStylePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "GameOverSummaryStylePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-game-over-summary-style-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.game_over_summary_style_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10146),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastGameOverSummaryStylePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectGameOverSummaryStyle(.minimal))
        XCTAssertFalse(assembly.setGameOverSummaryBoostHighContrast(false))
        XCTAssertFalse(assembly.setGameOverSummaryIncludeShareBadge(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.game_over_summary_style_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.gameOverSummaryStylePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetGameOverSummaryStylePreset?()
        XCTAssertNil(assembly.lastGameOverSummaryStylePresetError)
        XCTAssertEqual(assembly.gameOverSummaryStylePresetSnapshot, GameOverSummaryStylePresetSnapshot())
    }
    #endif
}
