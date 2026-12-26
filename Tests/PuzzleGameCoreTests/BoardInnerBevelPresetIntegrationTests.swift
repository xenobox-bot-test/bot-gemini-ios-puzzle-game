import XCTest
@testable import PuzzleGameCore

final class BoardInnerBevelPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardInnerBevelPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardInnerBevelPresetStore: InMemoryBoardInnerBevelPresetStore(),
            generator: SeededGenerator(seed: 10201)
        )
        XCTAssertEqual(assembly.boardInnerBevelPresetSnapshot, BoardInnerBevelPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardInnerBevelDepth(.medium))
        XCTAssertEqual(assembly.boardInnerBevelPresetSnapshot?.depth, .medium)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardInnerBevelPresetSnapshot)
        XCTAssertNil(rootView.boardInnerBevelPresetError)
        _ = rootView.body

        rootView.onSelectBoardInnerBevelDepth?(.carved)
        XCTAssertEqual(assembly.boardInnerBevelPresetSnapshot?.depth, .carved)

        rootView.onToggleBoardInnerBevelSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardInnerBevelPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleBoardInnerBevelMatchBoardCornerRadius?()
        XCTAssertFalse(assembly.boardInnerBevelPresetSnapshot?.matchBoardCornerRadius ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardInnerBevelPresetSnapshot, BoardInnerBevelPresetSnapshot())
        XCTAssertNil(assembly.lastBoardInnerBevelPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardInnerBevelPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardInnerBevelPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-inner-bevel-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_inner_bevel_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10202),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardInnerBevelPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardInnerBevelDepth(.flat))
        XCTAssertFalse(assembly.setBoardInnerBevelSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setBoardInnerBevelMatchBoardCornerRadius(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_inner_bevel_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardInnerBevelPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardInnerBevelPreset?()
        XCTAssertNil(assembly.lastBoardInnerBevelPresetError)
        XCTAssertEqual(assembly.boardInnerBevelPresetSnapshot, BoardInnerBevelPresetSnapshot())
    }
    #endif
}
