import XCTest
@testable import PuzzleGameCore

final class BoardGridGapPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardGridGapPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardGridGapPresetStore: InMemoryBoardGridGapPresetStore(),
            generator: SeededGenerator(seed: 10165)
        )
        XCTAssertEqual(assembly.boardGridGapPresetSnapshot, BoardGridGapPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardGridGap(.airy))
        XCTAssertEqual(assembly.boardGridGapPresetSnapshot?.gap, .airy)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardGridGapPresetSnapshot)
        XCTAssertNil(rootView.boardGridGapPresetError)
        _ = rootView.body

        rootView.onSelectBoardGridGap?(.wide)
        XCTAssertEqual(assembly.boardGridGapPresetSnapshot?.gap, .wide)

        rootView.onToggleBoardGridGapScaleForLargeBoards?()
        XCTAssertFalse(assembly.boardGridGapPresetSnapshot?.scaleForLargeBoards ?? true)

        rootView.onToggleBoardGridGapMatchOuterPadding?()
        XCTAssertTrue(assembly.boardGridGapPresetSnapshot?.matchOuterPadding ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardGridGapPresetSnapshot, BoardGridGapPresetSnapshot())
        XCTAssertNil(assembly.lastBoardGridGapPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardGridGapPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardGridGapPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-grid-gap-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_grid_gap_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10166),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardGridGapPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardGridGap(.tight))
        XCTAssertFalse(assembly.setBoardGridGapScaleForLargeBoards(false))
        XCTAssertFalse(assembly.setBoardGridGapMatchOuterPadding(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_grid_gap_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardGridGapPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardGridGapPreset?()
        XCTAssertNil(assembly.lastBoardGridGapPresetError)
        XCTAssertEqual(assembly.boardGridGapPresetSnapshot, BoardGridGapPresetSnapshot())
    }
    #endif
}
