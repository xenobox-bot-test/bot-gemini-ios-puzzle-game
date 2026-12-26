import XCTest
@testable import PuzzleGameCore

final class BoardTintOverlayPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardTintOverlayPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardTintOverlayPresetStore: InMemoryBoardTintOverlayPresetStore(),
            generator: SeededGenerator(seed: 10197)
        )
        XCTAssertEqual(assembly.boardTintOverlayPresetSnapshot, BoardTintOverlayPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardTintOverlayStrength(.mild))
        XCTAssertEqual(assembly.boardTintOverlayPresetSnapshot?.strength, .mild)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardTintOverlayPresetSnapshot)
        XCTAssertNil(rootView.boardTintOverlayPresetError)
        _ = rootView.body

        rootView.onSelectBoardTintOverlayStrength?(.vivid)
        XCTAssertEqual(assembly.boardTintOverlayPresetSnapshot?.strength, .vivid)

        rootView.onToggleBoardTintOverlayFollowSystemAppearance?()
        XCTAssertFalse(assembly.boardTintOverlayPresetSnapshot?.followSystemAppearance ?? true)

        rootView.onToggleBoardTintOverlayPauseWhenGameOver?()
        XCTAssertFalse(assembly.boardTintOverlayPresetSnapshot?.pauseWhenGameOver ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardTintOverlayPresetSnapshot, BoardTintOverlayPresetSnapshot())
        XCTAssertNil(assembly.lastBoardTintOverlayPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardTintOverlayPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardTintOverlayPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-tint-overlay-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_tint_overlay_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10198),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardTintOverlayPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardTintOverlayStrength(.none))
        XCTAssertFalse(assembly.setBoardTintOverlayFollowSystemAppearance(false))
        XCTAssertFalse(assembly.setBoardTintOverlayPauseWhenGameOver(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_tint_overlay_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardTintOverlayPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardTintOverlayPreset?()
        XCTAssertNil(assembly.lastBoardTintOverlayPresetError)
        XCTAssertEqual(assembly.boardTintOverlayPresetSnapshot, BoardTintOverlayPresetSnapshot())
    }
    #endif
}
