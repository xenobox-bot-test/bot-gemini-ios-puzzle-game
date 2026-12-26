import XCTest
@testable import PuzzleGameCore

final class BoardEdgeGlowPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardEdgeGlowPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardEdgeGlowPresetStore: InMemoryBoardEdgeGlowPresetStore(),
            generator: SeededGenerator(seed: 10219)
        )
        XCTAssertEqual(assembly.boardEdgeGlowPresetSnapshot, BoardEdgeGlowPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardEdgeGlowLevel(.vivid))
        XCTAssertEqual(assembly.boardEdgeGlowPresetSnapshot?.level, .vivid)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardEdgeGlowPresetSnapshot)
        XCTAssertNil(rootView.boardEdgeGlowPresetError)
        _ = rootView.body

        rootView.onSelectBoardEdgeGlowLevel?(.bright)
        XCTAssertEqual(assembly.boardEdgeGlowPresetSnapshot?.level, .bright)

        rootView.onToggleBoardEdgeGlowPulseOnBestScore?()
        XCTAssertFalse(assembly.boardEdgeGlowPresetSnapshot?.pulseOnBestScore ?? true)

        rootView.onToggleBoardEdgeGlowDimInLowPowerMode?()
        XCTAssertFalse(assembly.boardEdgeGlowPresetSnapshot?.dimInLowPowerMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardEdgeGlowPresetSnapshot, BoardEdgeGlowPresetSnapshot())
        XCTAssertNil(assembly.lastBoardEdgeGlowPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardEdgeGlowPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardEdgeGlowPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-edge-glow-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_edge_glow_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10220),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardEdgeGlowPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardEdgeGlowLevel(.off))
        XCTAssertFalse(assembly.setBoardEdgeGlowPulseOnBestScore(false))
        XCTAssertFalse(assembly.setBoardEdgeGlowDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_edge_glow_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardEdgeGlowPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardEdgeGlowPreset?()
        XCTAssertNil(assembly.lastBoardEdgeGlowPresetError)
        XCTAssertEqual(assembly.boardEdgeGlowPresetSnapshot, BoardEdgeGlowPresetSnapshot())
    }
    #endif
}
