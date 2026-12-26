import XCTest
@testable import PuzzleGameCore

final class BoardFrameGlowPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardFrameGlowPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardFrameGlowPresetStore: InMemoryBoardFrameGlowPresetStore(),
            generator: SeededGenerator(seed: 10209)
        )
        XCTAssertEqual(assembly.boardFrameGlowPresetSnapshot, BoardFrameGlowPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardFrameGlowLevel(.moderate))
        XCTAssertEqual(assembly.boardFrameGlowPresetSnapshot?.level, .moderate)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardFrameGlowPresetSnapshot)
        XCTAssertNil(rootView.boardFrameGlowPresetError)
        _ = rootView.body

        rootView.onSelectBoardFrameGlowLevel?(.vivid)
        XCTAssertEqual(assembly.boardFrameGlowPresetSnapshot?.level, .vivid)

        rootView.onToggleBoardFrameGlowTintWithTheme?()
        XCTAssertFalse(assembly.boardFrameGlowPresetSnapshot?.tintWithTheme ?? true)

        rootView.onToggleBoardFrameGlowSuppressInFocusMode?()
        XCTAssertFalse(assembly.boardFrameGlowPresetSnapshot?.suppressInFocusMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardFrameGlowPresetSnapshot, BoardFrameGlowPresetSnapshot())
        XCTAssertNil(assembly.lastBoardFrameGlowPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardFrameGlowPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardFrameGlowPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-frame-glow-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_frame_glow_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10210),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardFrameGlowPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardFrameGlowLevel(.off))
        XCTAssertFalse(assembly.setBoardFrameGlowTintWithTheme(false))
        XCTAssertFalse(assembly.setBoardFrameGlowSuppressInFocusMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_frame_glow_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardFrameGlowPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardFrameGlowPreset?()
        XCTAssertNil(assembly.lastBoardFrameGlowPresetError)
        XCTAssertEqual(assembly.boardFrameGlowPresetSnapshot, BoardFrameGlowPresetSnapshot())
    }
    #endif
}
