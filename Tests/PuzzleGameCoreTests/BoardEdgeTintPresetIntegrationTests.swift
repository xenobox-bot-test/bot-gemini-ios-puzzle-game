import XCTest
@testable import PuzzleGameCore

final class BoardEdgeTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardEdgeTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardEdgeTintPresetStore: InMemoryBoardEdgeTintPresetStore(),
            generator: SeededGenerator(seed: 10609)
        )
        XCTAssertEqual(assembly.boardEdgeTintPresetSnapshot, BoardEdgeTintPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardEdgeTintStyle(.cool))
        XCTAssertEqual(assembly.boardEdgeTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardEdgeTintPresetSnapshot)
        XCTAssertNil(rootView.boardEdgeTintPresetError)
        _ = rootView.body

        rootView.onSelectBoardEdgeTintStyle?(.warm)
        XCTAssertEqual(assembly.boardEdgeTintPresetSnapshot?.style, .warm)

        rootView.onToggleBoardEdgeTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardEdgeTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleBoardEdgeTintMatchAccentColor?()
        XCTAssertFalse(assembly.boardEdgeTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardEdgeTintPresetSnapshot, BoardEdgeTintPresetSnapshot())
        XCTAssertNil(assembly.lastBoardEdgeTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardEdgeTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardEdgeTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_edge_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10610),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardEdgeTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardEdgeTintStyle(.off))
        XCTAssertFalse(assembly.setBoardEdgeTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setBoardEdgeTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_edge_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardEdgeTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardEdgeTintPreset?()
        XCTAssertNil(assembly.lastBoardEdgeTintPresetError)
        XCTAssertEqual(assembly.boardEdgeTintPresetSnapshot, BoardEdgeTintPresetSnapshot())
    }
    #endif
}
