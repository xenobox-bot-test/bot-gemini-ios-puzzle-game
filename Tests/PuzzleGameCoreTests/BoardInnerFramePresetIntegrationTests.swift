import XCTest
@testable import PuzzleGameCore

final class BoardInnerFramePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardInnerFramePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardInnerFramePresetStore: InMemoryBoardInnerFramePresetStore(),
            generator: SeededGenerator(seed: 10391)
        )
        XCTAssertEqual(assembly.boardInnerFramePresetSnapshot, BoardInnerFramePresetSnapshot())

        XCTAssertTrue(assembly.selectBoardInnerFrameStyle(.crisp))
        XCTAssertEqual(assembly.boardInnerFramePresetSnapshot?.style, .crisp)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardInnerFramePresetSnapshot)
        XCTAssertNil(rootView.boardInnerFramePresetError)
        _ = rootView.body

        rootView.onSelectBoardInnerFrameStyle?(.bold)
        XCTAssertEqual(assembly.boardInnerFramePresetSnapshot?.style, .bold)

        rootView.onToggleBoardInnerFrameEmphasizeOnHighScore?()
        XCTAssertFalse(assembly.boardInnerFramePresetSnapshot?.emphasizeOnHighScore ?? true)

        rootView.onToggleBoardInnerFrameDimWhenPaused?()
        XCTAssertFalse(assembly.boardInnerFramePresetSnapshot?.dimWhenPaused ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardInnerFramePresetSnapshot, BoardInnerFramePresetSnapshot())
        XCTAssertNil(assembly.lastBoardInnerFramePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardInnerFramePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardInnerFramePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.board_inner_frame_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_inner_frame_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10392),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardInnerFramePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardInnerFrameStyle(.off))
        XCTAssertFalse(assembly.setBoardInnerFrameEmphasizeOnHighScore(false))
        XCTAssertFalse(assembly.setBoardInnerFrameDimWhenPaused(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_inner_frame_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardInnerFramePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardInnerFramePreset?()
        XCTAssertNil(assembly.lastBoardInnerFramePresetError)
        XCTAssertEqual(assembly.boardInnerFramePresetSnapshot, BoardInnerFramePresetSnapshot())
    }
    #endif
}
