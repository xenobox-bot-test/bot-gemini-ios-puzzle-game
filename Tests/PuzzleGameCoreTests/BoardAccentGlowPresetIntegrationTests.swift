import XCTest
@testable import PuzzleGameCore

final class BoardAccentGlowPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardAccentGlowPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardAccentGlowPresetStore: InMemoryBoardAccentGlowPresetStore(),
            generator: SeededGenerator(seed: 10511)
        )
        XCTAssertEqual(assembly.boardAccentGlowPresetSnapshot, BoardAccentGlowPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardAccentGlowStyle(.vivid))
        XCTAssertEqual(assembly.boardAccentGlowPresetSnapshot?.style, .vivid)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardAccentGlowPresetSnapshot)
        XCTAssertNil(rootView.boardAccentGlowPresetError)
        _ = rootView.body

        rootView.onSelectBoardAccentGlowStyle?(.radiant)
        XCTAssertEqual(assembly.boardAccentGlowPresetSnapshot?.style, .radiant)

        rootView.onToggleBoardAccentGlowReactToNewBest?()
        XCTAssertFalse(assembly.boardAccentGlowPresetSnapshot?.reactToNewBest ?? true)

        rootView.onToggleBoardAccentGlowDimInLowPowerMode?()
        XCTAssertFalse(assembly.boardAccentGlowPresetSnapshot?.dimInLowPowerMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardAccentGlowPresetSnapshot, BoardAccentGlowPresetSnapshot())
        XCTAssertNil(assembly.lastBoardAccentGlowPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardAccentGlowPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardAccentGlowPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.board_accent_glow_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_accent_glow_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10512),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardAccentGlowPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardAccentGlowStyle(.off))
        XCTAssertFalse(assembly.setBoardAccentGlowReactToNewBest(false))
        XCTAssertFalse(assembly.setBoardAccentGlowDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_accent_glow_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardAccentGlowPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardAccentGlowPreset?()
        XCTAssertNil(assembly.lastBoardAccentGlowPresetError)
        XCTAssertEqual(assembly.boardAccentGlowPresetSnapshot, BoardAccentGlowPresetSnapshot())
    }
    #endif
}
