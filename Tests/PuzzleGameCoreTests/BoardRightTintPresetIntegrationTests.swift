import XCTest
@testable import PuzzleGameCore

final class BoardRightTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardRightTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardRightTintPresetStore: InMemoryBoardRightTintPresetStore(),
            generator: SeededGenerator(seed: 10621)
        )
        XCTAssertEqual(assembly.boardRightTintPresetSnapshot, BoardRightTintPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardRightTintStyle(.cool))
        XCTAssertEqual(assembly.boardRightTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardRightTintPresetSnapshot)
        XCTAssertNil(rootView.boardRightTintPresetError)
        _ = rootView.body

        rootView.onSelectBoardRightTintStyle?(.warm)
        XCTAssertEqual(assembly.boardRightTintPresetSnapshot?.style, .warm)

        rootView.onToggleBoardRightTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardRightTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleBoardRightTintMatchAccentColor?()
        XCTAssertFalse(assembly.boardRightTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardRightTintPresetSnapshot, BoardRightTintPresetSnapshot())
        XCTAssertNil(assembly.lastBoardRightTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardRightTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardRightTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_right_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10622),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardRightTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardRightTintStyle(.off))
        XCTAssertFalse(assembly.setBoardRightTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setBoardRightTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_right_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardRightTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardRightTintPreset?()
        XCTAssertNil(assembly.lastBoardRightTintPresetError)
        XCTAssertEqual(assembly.boardRightTintPresetSnapshot, BoardRightTintPresetSnapshot())
    }
    #endif
}
