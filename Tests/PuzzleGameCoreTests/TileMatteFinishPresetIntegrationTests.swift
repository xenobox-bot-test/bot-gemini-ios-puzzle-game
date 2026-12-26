import XCTest
@testable import PuzzleGameCore

final class TileMatteFinishPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileMatteFinishPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileMatteFinishPresetStore: InMemoryTileMatteFinishPresetStore(),
            generator: SeededGenerator(seed: 10421)
        )
        XCTAssertEqual(assembly.tileMatteFinishPresetSnapshot, TileMatteFinishPresetSnapshot())

        XCTAssertTrue(assembly.selectTileMatteFinishStyle(.velvet))
        XCTAssertEqual(assembly.tileMatteFinishPresetSnapshot?.style, .velvet)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileMatteFinishPresetSnapshot)
        XCTAssertNil(rootView.tileMatteFinishPresetError)
        _ = rootView.body

        rootView.onSelectTileMatteFinishStyle?(.chalk)
        XCTAssertEqual(assembly.tileMatteFinishPresetSnapshot?.style, .chalk)

        rootView.onToggleTileMatteFinishEnhanceLowTiles?()
        XCTAssertFalse(assembly.tileMatteFinishPresetSnapshot?.enhanceLowTiles ?? true)

        rootView.onToggleTileMatteFinishReduceWhenPaused?()
        XCTAssertFalse(assembly.tileMatteFinishPresetSnapshot?.reduceWhenPaused ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileMatteFinishPresetSnapshot, TileMatteFinishPresetSnapshot())
        XCTAssertNil(assembly.lastTileMatteFinishPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileMatteFinishPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileMatteFinishPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.tile_matte_finish_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_matte_finish_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10422),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileMatteFinishPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileMatteFinishStyle(.off))
        XCTAssertFalse(assembly.setTileMatteFinishEnhanceLowTiles(false))
        XCTAssertFalse(assembly.setTileMatteFinishReduceWhenPaused(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_matte_finish_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileMatteFinishPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileMatteFinishPreset?()
        XCTAssertNil(assembly.lastTileMatteFinishPresetError)
        XCTAssertEqual(assembly.tileMatteFinishPresetSnapshot, TileMatteFinishPresetSnapshot())
    }
    #endif
}
