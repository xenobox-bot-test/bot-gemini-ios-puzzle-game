import XCTest
@testable import PuzzleGameCore

final class BoardSurfaceGrainPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardSurfaceGrainPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardSurfaceGrainPresetStore: InMemoryBoardSurfaceGrainPresetStore(),
            generator: SeededGenerator(seed: 10241)
        )
        XCTAssertEqual(assembly.boardSurfaceGrainPresetSnapshot, BoardSurfaceGrainPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardSurfaceGrainStyle(.paper))
        XCTAssertEqual(assembly.boardSurfaceGrainPresetSnapshot?.style, .paper)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardSurfaceGrainPresetSnapshot)
        XCTAssertNil(rootView.boardSurfaceGrainPresetError)
        _ = rootView.body

        rootView.onSelectBoardSurfaceGrainStyle?(.stone)
        XCTAssertEqual(assembly.boardSurfaceGrainPresetSnapshot?.style, .stone)

        rootView.onToggleBoardSurfaceGrainMatchBoardTheme?()
        XCTAssertFalse(assembly.boardSurfaceGrainPresetSnapshot?.matchBoardTheme ?? true)

        rootView.onToggleBoardSurfaceGrainSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardSurfaceGrainPresetSnapshot?.softenInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardSurfaceGrainPresetSnapshot, BoardSurfaceGrainPresetSnapshot())
        XCTAssertNil(assembly.lastBoardSurfaceGrainPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardSurfaceGrainPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardSurfaceGrainPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.board_surface_grain_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_surface_grain_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10242),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardSurfaceGrainPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardSurfaceGrainStyle(.off))
        XCTAssertFalse(assembly.setBoardSurfaceGrainMatchBoardTheme(false))
        XCTAssertFalse(assembly.setBoardSurfaceGrainSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_surface_grain_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardSurfaceGrainPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardSurfaceGrainPreset?()
        XCTAssertNil(assembly.lastBoardSurfaceGrainPresetError)
        XCTAssertEqual(assembly.boardSurfaceGrainPresetSnapshot, BoardSurfaceGrainPresetSnapshot())
    }
    #endif
}
