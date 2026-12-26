import XCTest
@testable import PuzzleGameCore

final class BoardGridStylePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardGridStylePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardGridStylePresetStore: InMemoryBoardGridStylePresetStore(),
            generator: SeededGenerator(seed: 10135)
        )
        XCTAssertEqual(assembly.boardGridStylePresetSnapshot, BoardGridStylePresetSnapshot())

        XCTAssertTrue(assembly.selectBoardGridStyle(.dotted))
        XCTAssertEqual(assembly.boardGridStylePresetSnapshot?.style, .dotted)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardGridStylePresetSnapshot)
        XCTAssertNil(rootView.boardGridStylePresetError)
        _ = rootView.body

        rootView.onSelectBoardGridStyle?(.accented)
        XCTAssertEqual(assembly.boardGridStylePresetSnapshot?.style, .accented)

        rootView.onToggleBoardGridScaleWithBoardSize?()
        XCTAssertFalse(assembly.boardGridStylePresetSnapshot?.scaleWithBoardSize ?? true)

        rootView.onToggleBoardGridBoostContrastInDarkMode?()
        XCTAssertFalse(assembly.boardGridStylePresetSnapshot?.boostContrastInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardGridStylePresetSnapshot, BoardGridStylePresetSnapshot())
        XCTAssertNil(assembly.lastBoardGridStylePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardGridStylePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardGridStylePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-grid-style-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_grid_style_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10136),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardGridStylePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardGridStyle(.dashed))
        XCTAssertFalse(assembly.setBoardGridScaleWithBoardSize(false))
        XCTAssertFalse(assembly.setBoardGridBoostContrastInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_grid_style_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardGridStylePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardGridStylePreset?()
        XCTAssertNil(assembly.lastBoardGridStylePresetError)
        XCTAssertEqual(assembly.boardGridStylePresetSnapshot, BoardGridStylePresetSnapshot())
    }
    #endif
}
