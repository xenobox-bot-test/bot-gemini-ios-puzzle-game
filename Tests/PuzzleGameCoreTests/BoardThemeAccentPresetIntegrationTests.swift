import XCTest
@testable import PuzzleGameCore

final class BoardThemeAccentPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardThemeAccentPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardThemeAccentPresetStore: InMemoryBoardThemeAccentPresetStore(),
            generator: SeededGenerator(seed: 10161)
        )
        XCTAssertEqual(assembly.boardThemeAccentPresetSnapshot, BoardThemeAccentPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardThemeAccent(.ocean))
        XCTAssertEqual(assembly.boardThemeAccentPresetSnapshot?.accent, .ocean)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardThemeAccentPresetSnapshot)
        XCTAssertNil(rootView.boardThemeAccentPresetError)
        _ = rootView.body

        rootView.onSelectBoardThemeAccent?(.coral)
        XCTAssertEqual(assembly.boardThemeAccentPresetSnapshot?.accent, .coral)

        rootView.onToggleBoardThemeSyncButtonsWithAccent?()
        XCTAssertFalse(assembly.boardThemeAccentPresetSnapshot?.syncButtonsWithAccent ?? true)

        rootView.onToggleBoardThemeBoostContrastInDarkMode?()
        XCTAssertFalse(assembly.boardThemeAccentPresetSnapshot?.boostContrastInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardThemeAccentPresetSnapshot, BoardThemeAccentPresetSnapshot())
        XCTAssertNil(assembly.lastBoardThemeAccentPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardThemeAccentPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardThemeAccentPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-theme-accent-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_theme_accent_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10162),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardThemeAccentPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardThemeAccent(.emerald))
        XCTAssertFalse(assembly.setBoardThemeSyncButtonsWithAccent(false))
        XCTAssertFalse(assembly.setBoardThemeBoostContrastInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_theme_accent_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardThemeAccentPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardThemeAccentPreset?()
        XCTAssertNil(assembly.lastBoardThemeAccentPresetError)
        XCTAssertEqual(assembly.boardThemeAccentPresetSnapshot, BoardThemeAccentPresetSnapshot())
    }
    #endif
}
