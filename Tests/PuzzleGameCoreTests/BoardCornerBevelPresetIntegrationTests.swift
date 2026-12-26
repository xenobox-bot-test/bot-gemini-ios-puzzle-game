import XCTest
@testable import PuzzleGameCore

final class BoardCornerBevelPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardCornerBevelPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardCornerBevelPresetStore: InMemoryBoardCornerBevelPresetStore(),
            generator: SeededGenerator(seed: 10231)
        )
        XCTAssertEqual(assembly.boardCornerBevelPresetSnapshot, BoardCornerBevelPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardCornerBevelStyle(.crisp))
        XCTAssertEqual(assembly.boardCornerBevelPresetSnapshot?.style, .crisp)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardCornerBevelPresetSnapshot)
        XCTAssertNil(rootView.boardCornerBevelPresetError)
        _ = rootView.body

        rootView.onSelectBoardCornerBevelStyle?(.pronounced)
        XCTAssertEqual(assembly.boardCornerBevelPresetSnapshot?.style, .pronounced)

        rootView.onToggleBoardCornerBevelMatchBoardTheme?()
        XCTAssertFalse(assembly.boardCornerBevelPresetSnapshot?.matchBoardTheme ?? true)

        rootView.onToggleBoardCornerBevelSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardCornerBevelPresetSnapshot?.softenInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardCornerBevelPresetSnapshot, BoardCornerBevelPresetSnapshot())
        XCTAssertNil(assembly.lastBoardCornerBevelPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardCornerBevelPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardCornerBevelPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-corner-bevel-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_corner_bevel_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10232),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardCornerBevelPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardCornerBevelStyle(.off))
        XCTAssertFalse(assembly.setBoardCornerBevelMatchBoardTheme(false))
        XCTAssertFalse(assembly.setBoardCornerBevelSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_corner_bevel_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardCornerBevelPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardCornerBevelPreset?()
        XCTAssertNil(assembly.lastBoardCornerBevelPresetError)
        XCTAssertEqual(assembly.boardCornerBevelPresetSnapshot, BoardCornerBevelPresetSnapshot())
    }
    #endif
}
