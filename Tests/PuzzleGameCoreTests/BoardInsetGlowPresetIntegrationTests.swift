import XCTest
@testable import PuzzleGameCore

final class BoardInsetGlowPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardInsetGlowPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardInsetGlowPresetStore: InMemoryBoardInsetGlowPresetStore(),
            generator: SeededGenerator(seed: 10541)
        )
        XCTAssertEqual(assembly.boardInsetGlowPresetSnapshot, BoardInsetGlowPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardInsetGlowStyle(.luminous))
        XCTAssertEqual(assembly.boardInsetGlowPresetSnapshot?.style, .luminous)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardInsetGlowPresetSnapshot)
        XCTAssertNil(rootView.boardInsetGlowPresetError)
        _ = rootView.body

        rootView.onSelectBoardInsetGlowStyle?(.vivid)
        XCTAssertEqual(assembly.boardInsetGlowPresetSnapshot?.style, .vivid)

        rootView.onToggleBoardInsetGlowBoostOnStreak?()
        XCTAssertFalse(assembly.boardInsetGlowPresetSnapshot?.boostOnStreak ?? true)

        rootView.onToggleBoardInsetGlowDimInLowPowerMode?()
        XCTAssertFalse(assembly.boardInsetGlowPresetSnapshot?.dimInLowPowerMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardInsetGlowPresetSnapshot, BoardInsetGlowPresetSnapshot())
        XCTAssertNil(assembly.lastBoardInsetGlowPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardInsetGlowPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardInsetGlowPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.board_inset_glow_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_inset_glow_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10542),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardInsetGlowPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardInsetGlowStyle(.off))
        XCTAssertFalse(assembly.setBoardInsetGlowBoostOnStreak(false))
        XCTAssertFalse(assembly.setBoardInsetGlowDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_inset_glow_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardInsetGlowPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardInsetGlowPreset?()
        XCTAssertNil(assembly.lastBoardInsetGlowPresetError)
        XCTAssertEqual(assembly.boardInsetGlowPresetSnapshot, BoardInsetGlowPresetSnapshot())
    }
    #endif
}
