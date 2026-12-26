import XCTest
@testable import PuzzleGameCore

final class BoardSubtleTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardSubtleTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardSubtleTintPresetStore: InMemoryBoardSubtleTintPresetStore(),
            generator: SeededGenerator(seed: 10605)
        )
        XCTAssertEqual(assembly.boardSubtleTintPresetSnapshot, BoardSubtleTintPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardSubtleTintStyle(.cool))
        XCTAssertEqual(assembly.boardSubtleTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardSubtleTintPresetSnapshot)
        XCTAssertNil(rootView.boardSubtleTintPresetError)
        _ = rootView.body

        rootView.onSelectBoardSubtleTintStyle?(.warm)
        XCTAssertEqual(assembly.boardSubtleTintPresetSnapshot?.style, .warm)

        rootView.onToggleBoardSubtleTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardSubtleTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleBoardSubtleTintMatchAccentColor?()
        XCTAssertFalse(assembly.boardSubtleTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardSubtleTintPresetSnapshot, BoardSubtleTintPresetSnapshot())
        XCTAssertNil(assembly.lastBoardSubtleTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardSubtleTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardSubtleTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_subtle_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10606),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardSubtleTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardSubtleTintStyle(.off))
        XCTAssertFalse(assembly.setBoardSubtleTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setBoardSubtleTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_subtle_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardSubtleTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardSubtleTintPreset?()
        XCTAssertNil(assembly.lastBoardSubtleTintPresetError)
        XCTAssertEqual(assembly.boardSubtleTintPresetSnapshot, BoardSubtleTintPresetSnapshot())
    }
    #endif
}
