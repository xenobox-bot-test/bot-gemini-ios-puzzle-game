import XCTest
@testable import PuzzleGameCore

final class BoardPanelTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardPanelTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardPanelTintPresetStore: InMemoryBoardPanelTintPresetStore(),
            generator: SeededGenerator(seed: 10301)
        )
        XCTAssertEqual(assembly.boardPanelTintPresetSnapshot, BoardPanelTintPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardPanelTintStyle(.warm))
        XCTAssertEqual(assembly.boardPanelTintPresetSnapshot?.style, .warm)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardPanelTintPresetSnapshot)
        XCTAssertNil(rootView.boardPanelTintPresetError)
        _ = rootView.body

        rootView.onSelectBoardPanelTintStyle?(.cool)
        XCTAssertEqual(assembly.boardPanelTintPresetSnapshot?.style, .cool)

        rootView.onToggleBoardPanelTintMatchBoardTheme?()
        XCTAssertFalse(assembly.boardPanelTintPresetSnapshot?.matchBoardTheme ?? true)

        rootView.onToggleBoardPanelTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardPanelTintPresetSnapshot?.softenInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardPanelTintPresetSnapshot, BoardPanelTintPresetSnapshot())
        XCTAssertNil(assembly.lastBoardPanelTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardPanelTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardPanelTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.board_panel_tint_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_panel_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10302),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardPanelTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardPanelTintStyle(.off))
        XCTAssertFalse(assembly.setBoardPanelTintMatchBoardTheme(false))
        XCTAssertFalse(assembly.setBoardPanelTintSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_panel_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardPanelTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardPanelTintPreset?()
        XCTAssertNil(assembly.lastBoardPanelTintPresetError)
        XCTAssertEqual(assembly.boardPanelTintPresetSnapshot, BoardPanelTintPresetSnapshot())
    }
    #endif
}
