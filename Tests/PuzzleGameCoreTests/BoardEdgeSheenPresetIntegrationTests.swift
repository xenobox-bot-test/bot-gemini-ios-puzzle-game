import XCTest
@testable import PuzzleGameCore

final class BoardEdgeSheenPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardEdgeSheenPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardEdgeSheenPresetStore: InMemoryBoardEdgeSheenPresetStore(),
            generator: SeededGenerator(seed: 10581)
        )
        XCTAssertEqual(assembly.boardEdgeSheenPresetSnapshot, BoardEdgeSheenPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardEdgeSheenStyle(.satin))
        XCTAssertEqual(assembly.boardEdgeSheenPresetSnapshot?.style, .satin)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardEdgeSheenPresetSnapshot)
        XCTAssertNil(rootView.boardEdgeSheenPresetError)
        _ = rootView.body

        rootView.onSelectBoardEdgeSheenStyle?(.bright)
        XCTAssertEqual(assembly.boardEdgeSheenPresetSnapshot?.style, .bright)

        rootView.onToggleBoardEdgeSheenSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardEdgeSheenPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleBoardEdgeSheenBoostOnCombo?()
        XCTAssertFalse(assembly.boardEdgeSheenPresetSnapshot?.boostOnCombo ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardEdgeSheenPresetSnapshot, BoardEdgeSheenPresetSnapshot())
        XCTAssertNil(assembly.lastBoardEdgeSheenPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardEdgeSheenPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardEdgeSheenPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-edge-sheen-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_edge_sheen_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10582),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardEdgeSheenPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardEdgeSheenStyle(.off))
        XCTAssertFalse(assembly.setBoardEdgeSheenSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setBoardEdgeSheenBoostOnCombo(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_edge_sheen_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardEdgeSheenPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardEdgeSheenPreset?()
        XCTAssertNil(assembly.lastBoardEdgeSheenPresetError)
        XCTAssertEqual(assembly.boardEdgeSheenPresetSnapshot, BoardEdgeSheenPresetSnapshot())
    }
    #endif
}
