import XCTest
@testable import PuzzleGameCore

final class TileRimLightPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileRimLightPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileRimLightPresetStore: InMemoryTileRimLightPresetStore(),
            generator: SeededGenerator(seed: 10221)
        )
        XCTAssertEqual(assembly.tileRimLightPresetSnapshot, TileRimLightPresetSnapshot())

        XCTAssertTrue(assembly.selectTileRimLightIntensity(.medium))
        XCTAssertEqual(assembly.tileRimLightPresetSnapshot?.intensity, .medium)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileRimLightPresetSnapshot)
        XCTAssertNil(rootView.tileRimLightPresetError)
        _ = rootView.body

        rootView.onSelectTileRimLightIntensity?(.bright)
        XCTAssertEqual(assembly.tileRimLightPresetSnapshot?.intensity, .bright)

        rootView.onToggleTileRimLightTopEdgeFocus?()
        XCTAssertFalse(assembly.tileRimLightPresetSnapshot?.topEdgeFocus ?? true)

        rootView.onToggleTileRimLightDimInLowPowerMode?()
        XCTAssertFalse(assembly.tileRimLightPresetSnapshot?.dimInLowPowerMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileRimLightPresetSnapshot, TileRimLightPresetSnapshot())
        XCTAssertNil(assembly.lastTileRimLightPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileRimLightPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileRimLightPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-rim-light-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_rim_light_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10222),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileRimLightPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileRimLightIntensity(.off))
        XCTAssertFalse(assembly.setTileRimLightTopEdgeFocus(false))
        XCTAssertFalse(assembly.setTileRimLightDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_rim_light_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileRimLightPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileRimLightPreset?()
        XCTAssertNil(assembly.lastTileRimLightPresetError)
        XCTAssertEqual(assembly.tileRimLightPresetSnapshot, TileRimLightPresetSnapshot())
    }
    #endif
}
