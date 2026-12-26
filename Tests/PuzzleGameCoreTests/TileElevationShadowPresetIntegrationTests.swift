import XCTest
@testable import PuzzleGameCore

final class TileElevationShadowPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileElevationShadowPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileElevationShadowPresetStore: InMemoryTileElevationShadowPresetStore(),
            generator: SeededGenerator(seed: 10151)
        )
        XCTAssertEqual(assembly.tileElevationShadowPresetSnapshot, TileElevationShadowPresetSnapshot())

        XCTAssertTrue(assembly.selectTileElevationShadowDepth(.lifted))
        XCTAssertEqual(assembly.tileElevationShadowPresetSnapshot?.depth, .lifted)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileElevationShadowPresetSnapshot)
        XCTAssertNil(rootView.tileElevationShadowPresetError)
        _ = rootView.body

        rootView.onSelectTileElevationShadowDepth?(.deep)
        XCTAssertEqual(assembly.tileElevationShadowPresetSnapshot?.depth, .deep)

        rootView.onToggleTileElevationShadowFlattenInDarkMode?()
        XCTAssertTrue(assembly.tileElevationShadowPresetSnapshot?.flattenInDarkMode ?? false)

        rootView.onToggleTileElevationShadowEmphasizeHighValueTiles?()
        XCTAssertFalse(assembly.tileElevationShadowPresetSnapshot?.emphasizeHighValueTiles ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileElevationShadowPresetSnapshot, TileElevationShadowPresetSnapshot())
        XCTAssertNil(assembly.lastTileElevationShadowPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileElevationShadowPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileElevationShadowPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-elevation-shadow-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_elevation_shadow_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10152),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileElevationShadowPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileElevationShadowDepth(.flat))
        XCTAssertFalse(assembly.setTileElevationShadowFlattenInDarkMode(true))
        XCTAssertFalse(assembly.setTileElevationShadowEmphasizeHighValueTiles(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_elevation_shadow_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileElevationShadowPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileElevationShadowPreset?()
        XCTAssertNil(assembly.lastTileElevationShadowPresetError)
        XCTAssertEqual(assembly.tileElevationShadowPresetSnapshot, TileElevationShadowPresetSnapshot())
    }
    #endif
}
