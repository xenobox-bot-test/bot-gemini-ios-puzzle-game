import XCTest
@testable import PuzzleGameCore

final class BoardEdgeTrimPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardEdgeTrimPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardEdgeTrimPresetStore: InMemoryBoardEdgeTrimPresetStore(),
            generator: SeededGenerator(seed: 10291)
        )
        XCTAssertEqual(assembly.boardEdgeTrimPresetSnapshot, BoardEdgeTrimPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardEdgeTrimStyle(.framed))
        XCTAssertEqual(assembly.boardEdgeTrimPresetSnapshot?.style, .framed)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardEdgeTrimPresetSnapshot)
        XCTAssertNil(rootView.boardEdgeTrimPresetError)
        _ = rootView.body

        rootView.onSelectBoardEdgeTrimStyle?(.accented)
        XCTAssertEqual(assembly.boardEdgeTrimPresetSnapshot?.style, .accented)

        rootView.onToggleBoardEdgeTrimMatchBoardTheme?()
        XCTAssertFalse(assembly.boardEdgeTrimPresetSnapshot?.matchBoardTheme ?? true)

        rootView.onToggleBoardEdgeTrimDimInLowPowerMode?()
        XCTAssertFalse(assembly.boardEdgeTrimPresetSnapshot?.dimInLowPowerMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardEdgeTrimPresetSnapshot, BoardEdgeTrimPresetSnapshot())
        XCTAssertNil(assembly.lastBoardEdgeTrimPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardEdgeTrimPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardEdgeTrimPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.board_edge_trim_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_edge_trim_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10292),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardEdgeTrimPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardEdgeTrimStyle(.off))
        XCTAssertFalse(assembly.setBoardEdgeTrimMatchBoardTheme(false))
        XCTAssertFalse(assembly.setBoardEdgeTrimDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_edge_trim_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardEdgeTrimPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardEdgeTrimPreset?()
        XCTAssertNil(assembly.lastBoardEdgeTrimPresetError)
        XCTAssertEqual(assembly.boardEdgeTrimPresetSnapshot, BoardEdgeTrimPresetSnapshot())
    }
    #endif
}
