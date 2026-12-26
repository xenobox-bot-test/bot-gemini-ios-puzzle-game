import XCTest
@testable import PuzzleGameCore

final class BoardSurfaceSheenPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardSurfaceSheenPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardSurfaceSheenPresetStore: InMemoryBoardSurfaceSheenPresetStore(),
            generator: SeededGenerator(seed: 10411)
        )
        XCTAssertEqual(assembly.boardSurfaceSheenPresetSnapshot, BoardSurfaceSheenPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardSurfaceSheenStyle(.satin))
        XCTAssertEqual(assembly.boardSurfaceSheenPresetSnapshot?.style, .satin)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardSurfaceSheenPresetSnapshot)
        XCTAssertNil(rootView.boardSurfaceSheenPresetError)
        _ = rootView.body

        rootView.onSelectBoardSurfaceSheenStyle?(.gloss)
        XCTAssertEqual(assembly.boardSurfaceSheenPresetSnapshot?.style, .gloss)

        rootView.onToggleBoardSurfaceSheenShiftWithTheme?()
        XCTAssertFalse(assembly.boardSurfaceSheenPresetSnapshot?.shiftWithTheme ?? true)

        rootView.onToggleBoardSurfaceSheenDimInLowPowerMode?()
        XCTAssertFalse(assembly.boardSurfaceSheenPresetSnapshot?.dimInLowPowerMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardSurfaceSheenPresetSnapshot, BoardSurfaceSheenPresetSnapshot())
        XCTAssertNil(assembly.lastBoardSurfaceSheenPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardSurfaceSheenPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardSurfaceSheenPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.board_surface_sheen_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_surface_sheen_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10412),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardSurfaceSheenPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardSurfaceSheenStyle(.off))
        XCTAssertFalse(assembly.setBoardSurfaceSheenShiftWithTheme(false))
        XCTAssertFalse(assembly.setBoardSurfaceSheenDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_surface_sheen_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardSurfaceSheenPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardSurfaceSheenPreset?()
        XCTAssertNil(assembly.lastBoardSurfaceSheenPresetError)
        XCTAssertEqual(assembly.boardSurfaceSheenPresetSnapshot, BoardSurfaceSheenPresetSnapshot())
    }
    #endif
}
