import XCTest
@testable import PuzzleGameCore

final class BoardBottomTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardBottomTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardBottomTintPresetStore: InMemoryBoardBottomTintPresetStore(),
            generator: SeededGenerator(seed: 10615)
        )
        XCTAssertEqual(assembly.boardBottomTintPresetSnapshot, BoardBottomTintPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardBottomTintStyle(.cool))
        XCTAssertEqual(assembly.boardBottomTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardBottomTintPresetSnapshot)
        XCTAssertNil(rootView.boardBottomTintPresetError)
        _ = rootView.body

        rootView.onSelectBoardBottomTintStyle?(.warm)
        XCTAssertEqual(assembly.boardBottomTintPresetSnapshot?.style, .warm)

        rootView.onToggleBoardBottomTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardBottomTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleBoardBottomTintMatchAccentColor?()
        XCTAssertFalse(assembly.boardBottomTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardBottomTintPresetSnapshot, BoardBottomTintPresetSnapshot())
        XCTAssertNil(assembly.lastBoardBottomTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardBottomTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardBottomTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_bottom_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10616),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardBottomTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardBottomTintStyle(.off))
        XCTAssertFalse(assembly.setBoardBottomTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setBoardBottomTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_bottom_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardBottomTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardBottomTintPreset?()
        XCTAssertNil(assembly.lastBoardBottomTintPresetError)
        XCTAssertEqual(assembly.boardBottomTintPresetSnapshot, BoardBottomTintPresetSnapshot())
    }
    #endif
}
