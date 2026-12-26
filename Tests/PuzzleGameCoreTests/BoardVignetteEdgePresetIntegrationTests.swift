import XCTest
@testable import PuzzleGameCore

final class BoardVignetteEdgePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardVignetteEdgePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardVignetteEdgePresetStore: InMemoryBoardVignetteEdgePresetStore(),
            generator: SeededGenerator(seed: 10331)
        )
        XCTAssertEqual(assembly.boardVignetteEdgePresetSnapshot, BoardVignetteEdgePresetSnapshot())

        XCTAssertTrue(assembly.selectBoardVignetteEdgeStyle(.medium))
        XCTAssertEqual(assembly.boardVignetteEdgePresetSnapshot?.style, .medium)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardVignetteEdgePresetSnapshot)
        XCTAssertNil(rootView.boardVignetteEdgePresetError)
        _ = rootView.body

        rootView.onSelectBoardVignetteEdgeStyle?(.dramatic)
        XCTAssertEqual(assembly.boardVignetteEdgePresetSnapshot?.style, .dramatic)

        rootView.onToggleBoardVignetteEdgeMatchBoardTheme?()
        XCTAssertFalse(assembly.boardVignetteEdgePresetSnapshot?.matchBoardTheme ?? true)

        rootView.onToggleBoardVignetteEdgeSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardVignetteEdgePresetSnapshot?.softenInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardVignetteEdgePresetSnapshot, BoardVignetteEdgePresetSnapshot())
        XCTAssertNil(assembly.lastBoardVignetteEdgePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardVignetteEdgePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardVignetteEdgePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.board_vignette_edge_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_vignette_edge_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10332),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardVignetteEdgePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardVignetteEdgeStyle(.off))
        XCTAssertFalse(assembly.setBoardVignetteEdgeMatchBoardTheme(false))
        XCTAssertFalse(assembly.setBoardVignetteEdgeSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_vignette_edge_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardVignetteEdgePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardVignetteEdgePreset?()
        XCTAssertNil(assembly.lastBoardVignetteEdgePresetError)
        XCTAssertEqual(assembly.boardVignetteEdgePresetSnapshot, BoardVignetteEdgePresetSnapshot())
    }
    #endif
}
