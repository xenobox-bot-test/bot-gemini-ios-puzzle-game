import XCTest
@testable import PuzzleGameCore

final class BoardInnerHighlightPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardInnerHighlightPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardInnerHighlightPresetStore: InMemoryBoardInnerHighlightPresetStore(),
            generator: SeededGenerator(seed: 10175)
        )
        XCTAssertEqual(assembly.boardInnerHighlightPresetSnapshot, BoardInnerHighlightPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardInnerHighlightStyle(.bevel))
        XCTAssertEqual(assembly.boardInnerHighlightPresetSnapshot?.style, .bevel)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardInnerHighlightPresetSnapshot)
        XCTAssertNil(rootView.boardInnerHighlightPresetError)
        _ = rootView.body

        rootView.onSelectBoardInnerHighlightStyle?(.sheen)
        XCTAssertEqual(assembly.boardInnerHighlightPresetSnapshot?.style, .sheen)

        rootView.onToggleBoardInnerHighlightSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardInnerHighlightPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleBoardInnerHighlightTopEdgeOnly?()
        XCTAssertFalse(assembly.boardInnerHighlightPresetSnapshot?.topEdgeOnly ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardInnerHighlightPresetSnapshot, BoardInnerHighlightPresetSnapshot())
        XCTAssertNil(assembly.lastBoardInnerHighlightPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardInnerHighlightPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardInnerHighlightPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-inner-highlight-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_inner_highlight_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10176),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardInnerHighlightPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardInnerHighlightStyle(.none))
        XCTAssertFalse(assembly.setBoardInnerHighlightSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setBoardInnerHighlightTopEdgeOnly(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_inner_highlight_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardInnerHighlightPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardInnerHighlightPreset?()
        XCTAssertNil(assembly.lastBoardInnerHighlightPresetError)
        XCTAssertEqual(assembly.boardInnerHighlightPresetSnapshot, BoardInnerHighlightPresetSnapshot())
    }
    #endif
}
