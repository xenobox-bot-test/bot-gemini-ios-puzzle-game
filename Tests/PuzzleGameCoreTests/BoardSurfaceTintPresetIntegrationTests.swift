import XCTest
@testable import PuzzleGameCore

final class BoardSurfaceTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardSurfaceTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardSurfaceTintPresetStore: InMemoryBoardSurfaceTintPresetStore(),
            generator: SeededGenerator(seed: 10641)
        )
        XCTAssertEqual(assembly.boardSurfaceTintPresetSnapshot, BoardSurfaceTintPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardSurfaceTintStyle(.cool))
        XCTAssertEqual(assembly.boardSurfaceTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardSurfaceTintPresetSnapshot)
        XCTAssertNil(rootView.boardSurfaceTintPresetError)
        _ = rootView.body

        rootView.onSelectBoardSurfaceTintStyle?(.warm)
        XCTAssertEqual(assembly.boardSurfaceTintPresetSnapshot?.style, .warm)

        rootView.onToggleBoardSurfaceTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardSurfaceTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleBoardSurfaceTintMatchAccentColor?()
        XCTAssertFalse(assembly.boardSurfaceTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardSurfaceTintPresetSnapshot, BoardSurfaceTintPresetSnapshot())
        XCTAssertNil(assembly.lastBoardSurfaceTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardSurfaceTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardSurfaceTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_surface_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10642),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardSurfaceTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardSurfaceTintStyle(.off))
        XCTAssertFalse(assembly.setBoardSurfaceTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setBoardSurfaceTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_surface_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardSurfaceTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardSurfaceTintPreset?()
        XCTAssertNil(assembly.lastBoardSurfaceTintPresetError)
        XCTAssertEqual(assembly.boardSurfaceTintPresetSnapshot, BoardSurfaceTintPresetSnapshot())
    }
    #endif
}
