import XCTest
@testable import PuzzleGameCore

final class BoardLeftTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardLeftTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardLeftTintPresetStore: InMemoryBoardLeftTintPresetStore(),
            generator: SeededGenerator(seed: 10619)
        )
        XCTAssertEqual(assembly.boardLeftTintPresetSnapshot, BoardLeftTintPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardLeftTintStyle(.cool))
        XCTAssertEqual(assembly.boardLeftTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardLeftTintPresetSnapshot)
        XCTAssertNil(rootView.boardLeftTintPresetError)
        _ = rootView.body

        rootView.onSelectBoardLeftTintStyle?(.warm)
        XCTAssertEqual(assembly.boardLeftTintPresetSnapshot?.style, .warm)

        rootView.onToggleBoardLeftTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardLeftTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleBoardLeftTintMatchAccentColor?()
        XCTAssertFalse(assembly.boardLeftTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardLeftTintPresetSnapshot, BoardLeftTintPresetSnapshot())
        XCTAssertNil(assembly.lastBoardLeftTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardLeftTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardLeftTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_left_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10620),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardLeftTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardLeftTintStyle(.off))
        XCTAssertFalse(assembly.setBoardLeftTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setBoardLeftTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_left_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardLeftTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardLeftTintPreset?()
        XCTAssertNil(assembly.lastBoardLeftTintPresetError)
        XCTAssertEqual(assembly.boardLeftTintPresetSnapshot, BoardLeftTintPresetSnapshot())
    }
    #endif
}
