import XCTest
@testable import PuzzleGameCore

final class BoardSoftBorderPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardSoftBorderPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardSoftBorderPresetStore: InMemoryBoardSoftBorderPresetStore(),
            generator: SeededGenerator(seed: 10471)
        )
        XCTAssertEqual(assembly.boardSoftBorderPresetSnapshot, BoardSoftBorderPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardSoftBorderStyle(.soft))
        XCTAssertEqual(assembly.boardSoftBorderPresetSnapshot?.style, .soft)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardSoftBorderPresetSnapshot)
        XCTAssertNil(rootView.boardSoftBorderPresetError)
        _ = rootView.body

        rootView.onSelectBoardSoftBorderStyle?(.plush)
        XCTAssertEqual(assembly.boardSoftBorderPresetSnapshot?.style, .plush)

        rootView.onToggleBoardSoftBorderHighlightActiveBoard?()
        XCTAssertFalse(assembly.boardSoftBorderPresetSnapshot?.highlightActiveBoard ?? true)

        rootView.onToggleBoardSoftBorderDimWhenPaused?()
        XCTAssertFalse(assembly.boardSoftBorderPresetSnapshot?.dimWhenPaused ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardSoftBorderPresetSnapshot, BoardSoftBorderPresetSnapshot())
        XCTAssertNil(assembly.lastBoardSoftBorderPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardSoftBorderPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardSoftBorderPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.board_soft_border_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_soft_border_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10472),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardSoftBorderPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardSoftBorderStyle(.off))
        XCTAssertFalse(assembly.setBoardSoftBorderHighlightActiveBoard(false))
        XCTAssertFalse(assembly.setBoardSoftBorderDimWhenPaused(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_soft_border_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardSoftBorderPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardSoftBorderPreset?()
        XCTAssertNil(assembly.lastBoardSoftBorderPresetError)
        XCTAssertEqual(assembly.boardSoftBorderPresetSnapshot, BoardSoftBorderPresetSnapshot())
    }
    #endif
}
