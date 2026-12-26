import XCTest
@testable import PuzzleGameCore

final class BoardCornerGlowPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardCornerGlowPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardCornerGlowPresetStore: InMemoryBoardCornerGlowPresetStore(),
            generator: SeededGenerator(seed: 10205)
        )
        XCTAssertEqual(assembly.boardCornerGlowPresetSnapshot, BoardCornerGlowPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardCornerGlowIntensity(.warm))
        XCTAssertEqual(assembly.boardCornerGlowPresetSnapshot?.intensity, .warm)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardCornerGlowPresetSnapshot)
        XCTAssertNil(rootView.boardCornerGlowPresetError)
        _ = rootView.body

        rootView.onSelectBoardCornerGlowIntensity?(.bright)
        XCTAssertEqual(assembly.boardCornerGlowPresetSnapshot?.intensity, .bright)

        rootView.onToggleBoardCornerGlowPulseOnNewBest?()
        XCTAssertFalse(assembly.boardCornerGlowPresetSnapshot?.pulseOnNewBest ?? true)

        rootView.onToggleBoardCornerGlowDisableInLowPowerMode?()
        XCTAssertFalse(assembly.boardCornerGlowPresetSnapshot?.disableInLowPowerMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardCornerGlowPresetSnapshot, BoardCornerGlowPresetSnapshot())
        XCTAssertNil(assembly.lastBoardCornerGlowPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardCornerGlowPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardCornerGlowPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-corner-glow-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_corner_glow_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10206),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardCornerGlowPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardCornerGlowIntensity(.off))
        XCTAssertFalse(assembly.setBoardCornerGlowPulseOnNewBest(false))
        XCTAssertFalse(assembly.setBoardCornerGlowDisableInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_corner_glow_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardCornerGlowPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardCornerGlowPreset?()
        XCTAssertNil(assembly.lastBoardCornerGlowPresetError)
        XCTAssertEqual(assembly.boardCornerGlowPresetSnapshot, BoardCornerGlowPresetSnapshot())
    }
    #endif
}
