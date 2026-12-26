import XCTest
@testable import PuzzleGameCore

final class TileEdgeFadePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileEdgeFadePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileEdgeFadePresetStore: InMemoryTileEdgeFadePresetStore(),
            generator: SeededGenerator(seed: 10531)
        )
        XCTAssertEqual(assembly.tileEdgeFadePresetSnapshot, TileEdgeFadePresetSnapshot())

        XCTAssertTrue(assembly.selectTileEdgeFadeStyle(.smooth))
        XCTAssertEqual(assembly.tileEdgeFadePresetSnapshot?.style, .smooth)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileEdgeFadePresetSnapshot)
        XCTAssertNil(rootView.tileEdgeFadePresetError)
        _ = rootView.body

        rootView.onSelectTileEdgeFadeStyle?(.deep)
        XCTAssertEqual(assembly.tileEdgeFadePresetSnapshot?.style, .deep)

        rootView.onToggleTileEdgeFadeSoftenLowTiles?()
        XCTAssertFalse(assembly.tileEdgeFadePresetSnapshot?.softenLowTiles ?? true)

        rootView.onToggleTileEdgeFadeReduceWhenPaused?()
        XCTAssertFalse(assembly.tileEdgeFadePresetSnapshot?.reduceWhenPaused ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileEdgeFadePresetSnapshot, TileEdgeFadePresetSnapshot())
        XCTAssertNil(assembly.lastTileEdgeFadePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileEdgeFadePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileEdgeFadePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.tile_edge_fade_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_edge_fade_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10532),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileEdgeFadePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileEdgeFadeStyle(.off))
        XCTAssertFalse(assembly.setTileEdgeFadeSoftenLowTiles(false))
        XCTAssertFalse(assembly.setTileEdgeFadeReduceWhenPaused(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_edge_fade_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileEdgeFadePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileEdgeFadePreset?()
        XCTAssertNil(assembly.lastTileEdgeFadePresetError)
        XCTAssertEqual(assembly.tileEdgeFadePresetSnapshot, TileEdgeFadePresetSnapshot())
    }
    #endif
}
