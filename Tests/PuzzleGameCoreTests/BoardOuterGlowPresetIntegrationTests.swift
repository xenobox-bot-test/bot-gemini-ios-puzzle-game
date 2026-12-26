import XCTest
@testable import PuzzleGameCore

final class BoardOuterGlowPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardOuterGlowPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardOuterGlowPresetStore: InMemoryBoardOuterGlowPresetStore(),
            generator: SeededGenerator(seed: 10213)
        )
        XCTAssertEqual(assembly.boardOuterGlowPresetSnapshot, BoardOuterGlowPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardOuterGlowIntensity(.luminous))
        XCTAssertEqual(assembly.boardOuterGlowPresetSnapshot?.intensity, .luminous)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardOuterGlowPresetSnapshot)
        XCTAssertNil(rootView.boardOuterGlowPresetError)
        _ = rootView.body

        rootView.onSelectBoardOuterGlowIntensity?(.radiant)
        XCTAssertEqual(assembly.boardOuterGlowPresetSnapshot?.intensity, .radiant)

        rootView.onToggleBoardOuterGlowPulseOnCombo?()
        XCTAssertFalse(assembly.boardOuterGlowPresetSnapshot?.pulseOnCombo ?? true)

        rootView.onToggleBoardOuterGlowDimInLowPowerMode?()
        XCTAssertFalse(assembly.boardOuterGlowPresetSnapshot?.dimInLowPowerMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardOuterGlowPresetSnapshot, BoardOuterGlowPresetSnapshot())
        XCTAssertNil(assembly.lastBoardOuterGlowPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardOuterGlowPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardOuterGlowPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-glow-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_outer_glow_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10214),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardOuterGlowPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardOuterGlowIntensity(.off))
        XCTAssertFalse(assembly.setBoardOuterGlowPulseOnCombo(false))
        XCTAssertFalse(assembly.setBoardOuterGlowDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_outer_glow_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardOuterGlowPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardOuterGlowPreset?()
        XCTAssertNil(assembly.lastBoardOuterGlowPresetError)
        XCTAssertEqual(assembly.boardOuterGlowPresetSnapshot, BoardOuterGlowPresetSnapshot())
    }
    #endif
}
