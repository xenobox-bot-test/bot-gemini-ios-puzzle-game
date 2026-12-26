import XCTest
@testable import PuzzleGameCore

final class BoardOuterTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardOuterTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardOuterTintPresetStore: InMemoryBoardOuterTintPresetStore(),
            generator: SeededGenerator(seed: 10601)
        )
        XCTAssertEqual(assembly.boardOuterTintPresetSnapshot, BoardOuterTintPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardOuterTintStyle(.cool))
        XCTAssertEqual(assembly.boardOuterTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardOuterTintPresetSnapshot)
        XCTAssertNil(rootView.boardOuterTintPresetError)
        _ = rootView.body

        rootView.onSelectBoardOuterTintStyle?(.warm)
        XCTAssertEqual(assembly.boardOuterTintPresetSnapshot?.style, .warm)

        rootView.onToggleBoardOuterTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardOuterTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleBoardOuterTintMatchAccentColor?()
        XCTAssertFalse(assembly.boardOuterTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardOuterTintPresetSnapshot, BoardOuterTintPresetSnapshot())
        XCTAssertNil(assembly.lastBoardOuterTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardOuterTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardOuterTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_outer_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10602),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardOuterTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardOuterTintStyle(.off))
        XCTAssertFalse(assembly.setBoardOuterTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setBoardOuterTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_outer_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardOuterTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardOuterTintPreset?()
        XCTAssertNil(assembly.lastBoardOuterTintPresetError)
        XCTAssertEqual(assembly.boardOuterTintPresetSnapshot, BoardOuterTintPresetSnapshot())
    }
    #endif
}
