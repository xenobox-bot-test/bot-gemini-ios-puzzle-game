import XCTest
@testable import PuzzleGameCore

final class BoardDepthRimPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardDepthRimPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardDepthRimPresetStore: InMemoryBoardDepthRimPresetStore(),
            generator: SeededGenerator(seed: 10321)
        )
        XCTAssertEqual(assembly.boardDepthRimPresetSnapshot, BoardDepthRimPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardDepthRimStyle(.medium))
        XCTAssertEqual(assembly.boardDepthRimPresetSnapshot?.style, .medium)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardDepthRimPresetSnapshot)
        XCTAssertNil(rootView.boardDepthRimPresetError)
        _ = rootView.body

        rootView.onSelectBoardDepthRimStyle?(.deep)
        XCTAssertEqual(assembly.boardDepthRimPresetSnapshot?.style, .deep)

        rootView.onToggleBoardDepthRimFollowScoreTier?()
        XCTAssertFalse(assembly.boardDepthRimPresetSnapshot?.followScoreTier ?? true)

        rootView.onToggleBoardDepthRimDimInLowPowerMode?()
        XCTAssertFalse(assembly.boardDepthRimPresetSnapshot?.dimInLowPowerMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardDepthRimPresetSnapshot, BoardDepthRimPresetSnapshot())
        XCTAssertNil(assembly.lastBoardDepthRimPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardDepthRimPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardDepthRimPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.board_depth_rim_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_depth_rim_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10322),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardDepthRimPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardDepthRimStyle(.off))
        XCTAssertFalse(assembly.setBoardDepthRimFollowScoreTier(false))
        XCTAssertFalse(assembly.setBoardDepthRimDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_depth_rim_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardDepthRimPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardDepthRimPreset?()
        XCTAssertNil(assembly.lastBoardDepthRimPresetError)
        XCTAssertEqual(assembly.boardDepthRimPresetSnapshot, BoardDepthRimPresetSnapshot())
    }
    #endif
}
