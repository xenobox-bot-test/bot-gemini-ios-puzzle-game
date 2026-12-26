import XCTest
@testable import PuzzleGameCore

final class BoardRimGlowPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardRimGlowPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardRimGlowPresetStore: InMemoryBoardRimGlowPresetStore(),
            generator: SeededGenerator(seed: 10431)
        )
        XCTAssertEqual(assembly.boardRimGlowPresetSnapshot, BoardRimGlowPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardRimGlowStyle(.halo))
        XCTAssertEqual(assembly.boardRimGlowPresetSnapshot?.style, .halo)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardRimGlowPresetSnapshot)
        XCTAssertNil(rootView.boardRimGlowPresetError)
        _ = rootView.body

        rootView.onSelectBoardRimGlowStyle?(.bright)
        XCTAssertEqual(assembly.boardRimGlowPresetSnapshot?.style, .bright)

        rootView.onToggleBoardRimGlowPulseOnHighScore?()
        XCTAssertFalse(assembly.boardRimGlowPresetSnapshot?.pulseOnHighScore ?? true)

        rootView.onToggleBoardRimGlowDimInLowPowerMode?()
        XCTAssertFalse(assembly.boardRimGlowPresetSnapshot?.dimInLowPowerMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardRimGlowPresetSnapshot, BoardRimGlowPresetSnapshot())
        XCTAssertNil(assembly.lastBoardRimGlowPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardRimGlowPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardRimGlowPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.board_rim_glow_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_rim_glow_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10432),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardRimGlowPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardRimGlowStyle(.off))
        XCTAssertFalse(assembly.setBoardRimGlowPulseOnHighScore(false))
        XCTAssertFalse(assembly.setBoardRimGlowDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_rim_glow_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardRimGlowPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardRimGlowPreset?()
        XCTAssertNil(assembly.lastBoardRimGlowPresetError)
        XCTAssertEqual(assembly.boardRimGlowPresetSnapshot, BoardRimGlowPresetSnapshot())
    }
    #endif
}
