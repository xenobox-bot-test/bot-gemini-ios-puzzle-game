import XCTest
@testable import PuzzleGameCore

final class BoardMatteFinishPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardMatteFinishPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardMatteFinishPresetStore: InMemoryBoardMatteFinishPresetStore(),
            generator: SeededGenerator(seed: 10227)
        )
        XCTAssertEqual(assembly.boardMatteFinishPresetSnapshot, BoardMatteFinishPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardMatteFinishLevel(.velvety))
        XCTAssertEqual(assembly.boardMatteFinishPresetSnapshot?.level, .velvety)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardMatteFinishPresetSnapshot)
        XCTAssertNil(rootView.boardMatteFinishPresetError)
        _ = rootView.body

        rootView.onSelectBoardMatteFinishLevel?(.deep)
        XCTAssertEqual(assembly.boardMatteFinishPresetSnapshot?.level, .deep)

        rootView.onToggleBoardMatteFinishWarmInDarkMode?()
        XCTAssertFalse(assembly.boardMatteFinishPresetSnapshot?.warmInDarkMode ?? true)

        rootView.onToggleBoardMatteFinishReduceInLowPowerMode?()
        XCTAssertFalse(assembly.boardMatteFinishPresetSnapshot?.reduceInLowPowerMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardMatteFinishPresetSnapshot, BoardMatteFinishPresetSnapshot())
        XCTAssertNil(assembly.lastBoardMatteFinishPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardMatteFinishPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardMatteFinishPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-matte-finish-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_matte_finish_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10228),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardMatteFinishPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardMatteFinishLevel(.off))
        XCTAssertFalse(assembly.setBoardMatteFinishWarmInDarkMode(false))
        XCTAssertFalse(assembly.setBoardMatteFinishReduceInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_matte_finish_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardMatteFinishPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardMatteFinishPreset?()
        XCTAssertNil(assembly.lastBoardMatteFinishPresetError)
        XCTAssertEqual(assembly.boardMatteFinishPresetSnapshot, BoardMatteFinishPresetSnapshot())
    }
    #endif
}
