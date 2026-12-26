import XCTest
@testable import PuzzleGameCore

final class BoardSurfaceTexturePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardSurfaceTexturePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardSurfaceTexturePresetStore: InMemoryBoardSurfaceTexturePresetStore(),
            generator: SeededGenerator(seed: 10179)
        )
        XCTAssertEqual(assembly.boardSurfaceTexturePresetSnapshot, BoardSurfaceTexturePresetSnapshot())

        XCTAssertTrue(assembly.selectBoardSurfaceTexture(.grain))
        XCTAssertEqual(assembly.boardSurfaceTexturePresetSnapshot?.texture, .grain)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardSurfaceTexturePresetSnapshot)
        XCTAssertNil(rootView.boardSurfaceTexturePresetError)
        _ = rootView.body

        rootView.onSelectBoardSurfaceTexture?(.slate)
        XCTAssertEqual(assembly.boardSurfaceTexturePresetSnapshot?.texture, .slate)

        rootView.onToggleBoardSurfaceTextureReduceInLowPowerMode?()
        XCTAssertFalse(assembly.boardSurfaceTexturePresetSnapshot?.reduceInLowPowerMode ?? true)

        rootView.onToggleBoardSurfaceTextureSubtleInDarkMode?()
        XCTAssertFalse(assembly.boardSurfaceTexturePresetSnapshot?.subtleInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardSurfaceTexturePresetSnapshot, BoardSurfaceTexturePresetSnapshot())
        XCTAssertNil(assembly.lastBoardSurfaceTexturePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardSurfaceTexturePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardSurfaceTexturePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-surface-texture-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_surface_texture_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10180),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardSurfaceTexturePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardSurfaceTexture(.none))
        XCTAssertFalse(assembly.setBoardSurfaceTextureReduceInLowPowerMode(false))
        XCTAssertFalse(assembly.setBoardSurfaceTextureSubtleInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_surface_texture_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardSurfaceTexturePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardSurfaceTexturePreset?()
        XCTAssertNil(assembly.lastBoardSurfaceTexturePresetError)
        XCTAssertEqual(assembly.boardSurfaceTexturePresetSnapshot, BoardSurfaceTexturePresetSnapshot())
    }
    #endif
}
