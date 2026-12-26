import XCTest
@testable import PuzzleGameCore

final class BoardTopTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardTopTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardTopTintPresetStore: InMemoryBoardTopTintPresetStore(),
            generator: SeededGenerator(seed: 10611)
        )
        XCTAssertEqual(assembly.boardTopTintPresetSnapshot, BoardTopTintPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardTopTintStyle(.cool))
        XCTAssertEqual(assembly.boardTopTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardTopTintPresetSnapshot)
        XCTAssertNil(rootView.boardTopTintPresetError)
        _ = rootView.body

        rootView.onSelectBoardTopTintStyle?(.warm)
        XCTAssertEqual(assembly.boardTopTintPresetSnapshot?.style, .warm)

        rootView.onToggleBoardTopTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardTopTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleBoardTopTintMatchAccentColor?()
        XCTAssertFalse(assembly.boardTopTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardTopTintPresetSnapshot, BoardTopTintPresetSnapshot())
        XCTAssertNil(assembly.lastBoardTopTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardTopTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardTopTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_top_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10612),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardTopTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardTopTintStyle(.off))
        XCTAssertFalse(assembly.setBoardTopTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setBoardTopTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_top_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardTopTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardTopTintPreset?()
        XCTAssertNil(assembly.lastBoardTopTintPresetError)
        XCTAssertEqual(assembly.boardTopTintPresetSnapshot, BoardTopTintPresetSnapshot())
    }
    #endif
}
