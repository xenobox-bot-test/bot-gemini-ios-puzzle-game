import XCTest
@testable import PuzzleGameCore

final class BoardInnerTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardInnerTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardInnerTintPresetStore: InMemoryBoardInnerTintPresetStore(),
            generator: SeededGenerator(seed: 10631)
        )
        XCTAssertEqual(assembly.boardInnerTintPresetSnapshot, BoardInnerTintPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardInnerTintStyle(.cool))
        XCTAssertEqual(assembly.boardInnerTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardInnerTintPresetSnapshot)
        XCTAssertNil(rootView.boardInnerTintPresetError)
        _ = rootView.body

        rootView.onSelectBoardInnerTintStyle?(.warm)
        XCTAssertEqual(assembly.boardInnerTintPresetSnapshot?.style, .warm)

        rootView.onToggleBoardInnerTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardInnerTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleBoardInnerTintMatchAccentColor?()
        XCTAssertFalse(assembly.boardInnerTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardInnerTintPresetSnapshot, BoardInnerTintPresetSnapshot())
        XCTAssertNil(assembly.lastBoardInnerTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardInnerTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardInnerTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_inner_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10632),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardInnerTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardInnerTintStyle(.off))
        XCTAssertFalse(assembly.setBoardInnerTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setBoardInnerTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_inner_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardInnerTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardInnerTintPreset?()
        XCTAssertNil(assembly.lastBoardInnerTintPresetError)
        XCTAssertEqual(assembly.boardInnerTintPresetSnapshot, BoardInnerTintPresetSnapshot())
    }
    #endif
}
