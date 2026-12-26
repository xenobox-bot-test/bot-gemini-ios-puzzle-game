import XCTest
@testable import PuzzleGameCore

final class BoardMatBorderPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardMatBorderPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardMatBorderPresetStore: InMemoryBoardMatBorderPresetStore(),
            generator: SeededGenerator(seed: 10521)
        )
        XCTAssertEqual(assembly.boardMatBorderPresetSnapshot, BoardMatBorderPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardMatBorderStyle(.classic))
        XCTAssertEqual(assembly.boardMatBorderPresetSnapshot?.style, .classic)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardMatBorderPresetSnapshot)
        XCTAssertNil(rootView.boardMatBorderPresetError)
        _ = rootView.body

        rootView.onSelectBoardMatBorderStyle?(.framed)
        XCTAssertEqual(assembly.boardMatBorderPresetSnapshot?.style, .framed)

        rootView.onToggleBoardMatBorderExpandOnLargeBoard?()
        XCTAssertFalse(assembly.boardMatBorderPresetSnapshot?.expandOnLargeBoard ?? true)

        rootView.onToggleBoardMatBorderMuteInDarkMode?()
        XCTAssertFalse(assembly.boardMatBorderPresetSnapshot?.muteInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardMatBorderPresetSnapshot, BoardMatBorderPresetSnapshot())
        XCTAssertNil(assembly.lastBoardMatBorderPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardMatBorderPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardMatBorderPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.board_mat_border_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_mat_border_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10522),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardMatBorderPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardMatBorderStyle(.off))
        XCTAssertFalse(assembly.setBoardMatBorderExpandOnLargeBoard(false))
        XCTAssertFalse(assembly.setBoardMatBorderMuteInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_mat_border_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardMatBorderPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardMatBorderPreset?()
        XCTAssertNil(assembly.lastBoardMatBorderPresetError)
        XCTAssertEqual(assembly.boardMatBorderPresetSnapshot, BoardMatBorderPresetSnapshot())
    }
    #endif
}
