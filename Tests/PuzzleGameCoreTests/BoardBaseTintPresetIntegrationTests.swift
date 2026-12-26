import XCTest
@testable import PuzzleGameCore

final class BoardBaseTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardBaseTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardBaseTintPresetStore: InMemoryBoardBaseTintPresetStore(),
            generator: SeededGenerator(seed: 10637)
        )
        XCTAssertEqual(assembly.boardBaseTintPresetSnapshot, BoardBaseTintPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardBaseTintStyle(.cool))
        XCTAssertEqual(assembly.boardBaseTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardBaseTintPresetSnapshot)
        XCTAssertNil(rootView.boardBaseTintPresetError)
        _ = rootView.body

        rootView.onSelectBoardBaseTintStyle?(.warm)
        XCTAssertEqual(assembly.boardBaseTintPresetSnapshot?.style, .warm)

        rootView.onToggleBoardBaseTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardBaseTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleBoardBaseTintMatchAccentColor?()
        XCTAssertFalse(assembly.boardBaseTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardBaseTintPresetSnapshot, BoardBaseTintPresetSnapshot())
        XCTAssertNil(assembly.lastBoardBaseTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardBaseTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardBaseTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_base_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10638),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardBaseTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardBaseTintStyle(.off))
        XCTAssertFalse(assembly.setBoardBaseTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setBoardBaseTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_base_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardBaseTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardBaseTintPreset?()
        XCTAssertNil(assembly.lastBoardBaseTintPresetError)
        XCTAssertEqual(assembly.boardBaseTintPresetSnapshot, BoardBaseTintPresetSnapshot())
    }
    #endif
}
