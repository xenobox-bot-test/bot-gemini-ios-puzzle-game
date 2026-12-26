import XCTest
@testable import PuzzleGameCore

final class TileInnerBevelPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileInnerBevelPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileInnerBevelPresetStore: InMemoryTileInnerBevelPresetStore(),
            generator: SeededGenerator(seed: 10187)
        )
        XCTAssertEqual(assembly.tileInnerBevelPresetSnapshot, TileInnerBevelPresetSnapshot())

        XCTAssertTrue(assembly.selectTileInnerBevelDepth(.sculpted))
        XCTAssertEqual(assembly.tileInnerBevelPresetSnapshot?.depth, .sculpted)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileInnerBevelPresetSnapshot)
        XCTAssertNil(rootView.tileInnerBevelPresetError)
        _ = rootView.body

        rootView.onSelectTileInnerBevelDepth?(.deep)
        XCTAssertEqual(assembly.tileInnerBevelPresetSnapshot?.depth, .deep)

        rootView.onToggleTileInnerBevelFlipInDarkMode?()
        XCTAssertTrue(assembly.tileInnerBevelPresetSnapshot?.flipInDarkMode ?? false)

        rootView.onToggleTileInnerBevelSoftenLowValueTiles?()
        XCTAssertFalse(assembly.tileInnerBevelPresetSnapshot?.softenLowValueTiles ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileInnerBevelPresetSnapshot, TileInnerBevelPresetSnapshot())
        XCTAssertNil(assembly.lastTileInnerBevelPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileInnerBevelPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileInnerBevelPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-inner-bevel-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_inner_bevel_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10188),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileInnerBevelPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileInnerBevelDepth(.flat))
        XCTAssertFalse(assembly.setTileInnerBevelFlipInDarkMode(true))
        XCTAssertFalse(assembly.setTileInnerBevelSoftenLowValueTiles(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_inner_bevel_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileInnerBevelPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileInnerBevelPreset?()
        XCTAssertNil(assembly.lastTileInnerBevelPresetError)
        XCTAssertEqual(assembly.tileInnerBevelPresetSnapshot, TileInnerBevelPresetSnapshot())
    }
    #endif
}
