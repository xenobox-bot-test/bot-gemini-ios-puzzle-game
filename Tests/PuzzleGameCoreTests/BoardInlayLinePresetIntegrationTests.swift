import XCTest
@testable import PuzzleGameCore

final class BoardInlayLinePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardInlayLinePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardInlayLinePresetStore: InMemoryBoardInlayLinePresetStore(),
            generator: SeededGenerator(seed: 10351)
        )
        XCTAssertEqual(assembly.boardInlayLinePresetSnapshot, BoardInlayLinePresetSnapshot())

        XCTAssertTrue(assembly.selectBoardInlayLineStyle(.inset))
        XCTAssertEqual(assembly.boardInlayLinePresetSnapshot?.style, .inset)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardInlayLinePresetSnapshot)
        XCTAssertNil(rootView.boardInlayLinePresetError)
        _ = rootView.body

        rootView.onSelectBoardInlayLineStyle?(.framed)
        XCTAssertEqual(assembly.boardInlayLinePresetSnapshot?.style, .framed)

        rootView.onToggleBoardInlayLineFollowScoreTier?()
        XCTAssertFalse(assembly.boardInlayLinePresetSnapshot?.followScoreTier ?? true)

        rootView.onToggleBoardInlayLineDimInLowPowerMode?()
        XCTAssertFalse(assembly.boardInlayLinePresetSnapshot?.dimInLowPowerMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardInlayLinePresetSnapshot, BoardInlayLinePresetSnapshot())
        XCTAssertNil(assembly.lastBoardInlayLinePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardInlayLinePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardInlayLinePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.board_inlay_line_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_inlay_line_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10352),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardInlayLinePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardInlayLineStyle(.off))
        XCTAssertFalse(assembly.setBoardInlayLineFollowScoreTier(false))
        XCTAssertFalse(assembly.setBoardInlayLineDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_inlay_line_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardInlayLinePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardInlayLinePreset?()
        XCTAssertNil(assembly.lastBoardInlayLinePresetError)
        XCTAssertEqual(assembly.boardInlayLinePresetSnapshot, BoardInlayLinePresetSnapshot())
    }
    #endif
}
