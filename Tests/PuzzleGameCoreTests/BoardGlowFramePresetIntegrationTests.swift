import XCTest
@testable import PuzzleGameCore

final class BoardGlowFramePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardGlowFramePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardGlowFramePresetStore: InMemoryBoardGlowFramePresetStore(),
            generator: SeededGenerator(seed: 10129)
        )
        XCTAssertEqual(assembly.boardGlowFramePresetSnapshot, BoardGlowFramePresetSnapshot())

        XCTAssertTrue(assembly.selectBoardGlowFrameStyle(.aurora))
        XCTAssertEqual(assembly.boardGlowFramePresetSnapshot?.style, .aurora)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardGlowFramePresetSnapshot)
        XCTAssertNil(rootView.boardGlowFramePresetError)
        _ = rootView.body

        rootView.onSelectBoardGlowFrameStyle?(.neon)
        XCTAssertEqual(assembly.boardGlowFramePresetSnapshot?.style, .neon)

        rootView.onToggleBoardGlowFramePulseOnCombo?()
        XCTAssertFalse(assembly.boardGlowFramePresetSnapshot?.pulseOnCombo ?? true)

        rootView.onToggleBoardGlowFrameDimInLowPowerMode?()
        XCTAssertFalse(assembly.boardGlowFramePresetSnapshot?.dimInLowPowerMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardGlowFramePresetSnapshot, BoardGlowFramePresetSnapshot())
        XCTAssertNil(assembly.lastBoardGlowFramePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardGlowFramePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardGlowFramePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-glow-frame-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_glow_frame_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10130),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardGlowFramePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardGlowFrameStyle(.off))
        XCTAssertFalse(assembly.setBoardGlowFramePulseOnCombo(false))
        XCTAssertFalse(assembly.setBoardGlowFrameDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_glow_frame_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardGlowFramePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardGlowFramePreset?()
        XCTAssertNil(assembly.lastBoardGlowFramePresetError)
        XCTAssertEqual(assembly.boardGlowFramePresetSnapshot, BoardGlowFramePresetSnapshot())
    }
    #endif
}
