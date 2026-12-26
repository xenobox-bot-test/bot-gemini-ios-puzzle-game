import XCTest
@testable import PuzzleGameCore

final class BoardOuterBevelPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardOuterBevelPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardOuterBevelPresetStore: InMemoryBoardOuterBevelPresetStore(),
            generator: SeededGenerator(seed: 10451)
        )
        XCTAssertEqual(assembly.boardOuterBevelPresetSnapshot, BoardOuterBevelPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardOuterBevelStyle(.medium))
        XCTAssertEqual(assembly.boardOuterBevelPresetSnapshot?.style, .medium)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardOuterBevelPresetSnapshot)
        XCTAssertNil(rootView.boardOuterBevelPresetError)
        _ = rootView.body

        rootView.onSelectBoardOuterBevelStyle?(.deep)
        XCTAssertEqual(assembly.boardOuterBevelPresetSnapshot?.style, .deep)

        rootView.onToggleBoardOuterBevelEmphasizeInFocusMode?()
        XCTAssertFalse(assembly.boardOuterBevelPresetSnapshot?.emphasizeInFocusMode ?? true)

        rootView.onToggleBoardOuterBevelSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardOuterBevelPresetSnapshot?.softenInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardOuterBevelPresetSnapshot, BoardOuterBevelPresetSnapshot())
        XCTAssertNil(assembly.lastBoardOuterBevelPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardOuterBevelPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardOuterBevelPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.board_outer_bevel_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_outer_bevel_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10452),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardOuterBevelPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardOuterBevelStyle(.off))
        XCTAssertFalse(assembly.setBoardOuterBevelEmphasizeInFocusMode(false))
        XCTAssertFalse(assembly.setBoardOuterBevelSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_outer_bevel_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardOuterBevelPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardOuterBevelPreset?()
        XCTAssertNil(assembly.lastBoardOuterBevelPresetError)
        XCTAssertEqual(assembly.boardOuterBevelPresetSnapshot, BoardOuterBevelPresetSnapshot())
    }
    #endif
}
