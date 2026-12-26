import XCTest
@testable import PuzzleGameCore

final class BoardBackdropPatternPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardBackdropPatternPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardBackdropPatternPresetStore: InMemoryBoardBackdropPatternPresetStore(),
            generator: SeededGenerator(seed: 10189)
        )
        XCTAssertEqual(assembly.boardBackdropPatternPresetSnapshot, BoardBackdropPatternPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardBackdropPattern(.diagonalLines))
        XCTAssertEqual(assembly.boardBackdropPatternPresetSnapshot?.pattern, .diagonalLines)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardBackdropPatternPresetSnapshot)
        XCTAssertNil(rootView.boardBackdropPatternPresetError)
        _ = rootView.body

        rootView.onSelectBoardBackdropPattern?(.softGrid)
        XCTAssertEqual(assembly.boardBackdropPatternPresetSnapshot?.pattern, .softGrid)

        rootView.onToggleBoardBackdropPatternHideInLowPowerMode?()
        XCTAssertFalse(assembly.boardBackdropPatternPresetSnapshot?.hideInLowPowerMode ?? true)

        rootView.onToggleBoardBackdropPatternDimBehindTiles?()
        XCTAssertFalse(assembly.boardBackdropPatternPresetSnapshot?.dimBehindTiles ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardBackdropPatternPresetSnapshot, BoardBackdropPatternPresetSnapshot())
        XCTAssertNil(assembly.lastBoardBackdropPatternPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardBackdropPatternPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardBackdropPatternPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-backdrop-pattern-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_backdrop_pattern_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10190),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardBackdropPatternPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardBackdropPattern(.none))
        XCTAssertFalse(assembly.setBoardBackdropPatternHideInLowPowerMode(false))
        XCTAssertFalse(assembly.setBoardBackdropPatternDimBehindTiles(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_backdrop_pattern_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardBackdropPatternPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardBackdropPatternPreset?()
        XCTAssertNil(assembly.lastBoardBackdropPatternPresetError)
        XCTAssertEqual(assembly.boardBackdropPatternPresetSnapshot, BoardBackdropPatternPresetSnapshot())
    }
    #endif
}
