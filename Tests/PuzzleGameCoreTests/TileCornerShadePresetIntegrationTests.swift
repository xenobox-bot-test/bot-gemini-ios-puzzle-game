import XCTest
@testable import PuzzleGameCore

final class TileCornerShadePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileCornerShadePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileCornerShadePresetStore: InMemoryTileCornerShadePresetStore(),
            generator: SeededGenerator(seed: 10207)
        )
        XCTAssertEqual(assembly.tileCornerShadePresetSnapshot, TileCornerShadePresetSnapshot())

        XCTAssertTrue(assembly.selectTileCornerShadeStrength(.medium))
        XCTAssertEqual(assembly.tileCornerShadePresetSnapshot?.strength, .medium)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileCornerShadePresetSnapshot)
        XCTAssertNil(rootView.tileCornerShadePresetError)
        _ = rootView.body

        rootView.onSelectTileCornerShadeStrength?(.deep)
        XCTAssertEqual(assembly.tileCornerShadePresetSnapshot?.strength, .deep)

        rootView.onToggleTileCornerShadeBottomCornersOnly?()
        XCTAssertFalse(assembly.tileCornerShadePresetSnapshot?.bottomCornersOnly ?? true)

        rootView.onToggleTileCornerShadeReduceInDarkMode?()
        XCTAssertFalse(assembly.tileCornerShadePresetSnapshot?.reduceInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileCornerShadePresetSnapshot, TileCornerShadePresetSnapshot())
        XCTAssertNil(assembly.lastTileCornerShadePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileCornerShadePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileCornerShadePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-corner-shade-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_corner_shade_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10208),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileCornerShadePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileCornerShadeStrength(.none))
        XCTAssertFalse(assembly.setTileCornerShadeBottomCornersOnly(false))
        XCTAssertFalse(assembly.setTileCornerShadeReduceInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_corner_shade_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileCornerShadePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileCornerShadePreset?()
        XCTAssertNil(assembly.lastTileCornerShadePresetError)
        XCTAssertEqual(assembly.tileCornerShadePresetSnapshot, TileCornerShadePresetSnapshot())
    }
    #endif
}
