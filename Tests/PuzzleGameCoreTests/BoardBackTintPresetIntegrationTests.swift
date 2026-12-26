import XCTest
@testable import PuzzleGameCore

final class BoardBackTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardBackTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardBackTintPresetStore: InMemoryBoardBackTintPresetStore(),
            generator: SeededGenerator(seed: 10633)
        )
        XCTAssertEqual(assembly.boardBackTintPresetSnapshot, BoardBackTintPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardBackTintStyle(.cool))
        XCTAssertEqual(assembly.boardBackTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardBackTintPresetSnapshot)
        XCTAssertNil(rootView.boardBackTintPresetError)
        _ = rootView.body

        rootView.onSelectBoardBackTintStyle?(.warm)
        XCTAssertEqual(assembly.boardBackTintPresetSnapshot?.style, .warm)

        rootView.onToggleBoardBackTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardBackTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleBoardBackTintMatchAccentColor?()
        XCTAssertFalse(assembly.boardBackTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardBackTintPresetSnapshot, BoardBackTintPresetSnapshot())
        XCTAssertNil(assembly.lastBoardBackTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardBackTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardBackTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_back_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10634),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardBackTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardBackTintStyle(.off))
        XCTAssertFalse(assembly.setBoardBackTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setBoardBackTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_back_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardBackTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardBackTintPreset?()
        XCTAssertNil(assembly.lastBoardBackTintPresetError)
        XCTAssertEqual(assembly.boardBackTintPresetSnapshot, BoardBackTintPresetSnapshot())
    }
    #endif
}
