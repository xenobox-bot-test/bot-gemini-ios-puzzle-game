import XCTest
@testable import PuzzleGameCore

final class BoardCenterTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardCenterTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardCenterTintPresetStore: InMemoryBoardCenterTintPresetStore(),
            generator: SeededGenerator(seed: 10627)
        )
        XCTAssertEqual(assembly.boardCenterTintPresetSnapshot, BoardCenterTintPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardCenterTintStyle(.cool))
        XCTAssertEqual(assembly.boardCenterTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardCenterTintPresetSnapshot)
        XCTAssertNil(rootView.boardCenterTintPresetError)
        _ = rootView.body

        rootView.onSelectBoardCenterTintStyle?(.warm)
        XCTAssertEqual(assembly.boardCenterTintPresetSnapshot?.style, .warm)

        rootView.onToggleBoardCenterTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardCenterTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleBoardCenterTintMatchAccentColor?()
        XCTAssertFalse(assembly.boardCenterTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardCenterTintPresetSnapshot, BoardCenterTintPresetSnapshot())
        XCTAssertNil(assembly.lastBoardCenterTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardCenterTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardCenterTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_center_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10628),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardCenterTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardCenterTintStyle(.off))
        XCTAssertFalse(assembly.setBoardCenterTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setBoardCenterTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_center_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardCenterTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardCenterTintPreset?()
        XCTAssertNil(assembly.lastBoardCenterTintPresetError)
        XCTAssertEqual(assembly.boardCenterTintPresetSnapshot, BoardCenterTintPresetSnapshot())
    }
    #endif
}
