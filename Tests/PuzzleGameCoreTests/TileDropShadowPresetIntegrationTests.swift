import XCTest
@testable import PuzzleGameCore

final class TileDropShadowPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileDropShadowPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileDropShadowPresetStore: InMemoryTileDropShadowPresetStore(),
            generator: SeededGenerator(seed: 10211)
        )
        XCTAssertEqual(assembly.tileDropShadowPresetSnapshot, TileDropShadowPresetSnapshot())

        XCTAssertTrue(assembly.selectTileDropShadowDepth(.medium))
        XCTAssertEqual(assembly.tileDropShadowPresetSnapshot?.depth, .medium)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileDropShadowPresetSnapshot)
        XCTAssertNil(rootView.tileDropShadowPresetError)
        _ = rootView.body

        rootView.onSelectTileDropShadowDepth?(.deep)
        XCTAssertEqual(assembly.tileDropShadowPresetSnapshot?.depth, .deep)

        rootView.onToggleTileDropShadowReduceInDarkMode?()
        XCTAssertFalse(assembly.tileDropShadowPresetSnapshot?.reduceInDarkMode ?? true)

        rootView.onToggleTileDropShadowHighTilesOnly?()
        XCTAssertTrue(assembly.tileDropShadowPresetSnapshot?.highTilesOnly ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileDropShadowPresetSnapshot, TileDropShadowPresetSnapshot())
        XCTAssertNil(assembly.lastTileDropShadowPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileDropShadowPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileDropShadowPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-drop-shadow-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_drop_shadow_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10212),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileDropShadowPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileDropShadowDepth(.none))
        XCTAssertFalse(assembly.setTileDropShadowReduceInDarkMode(false))
        XCTAssertFalse(assembly.setTileDropShadowHighTilesOnly(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_drop_shadow_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileDropShadowPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileDropShadowPreset?()
        XCTAssertNil(assembly.lastTileDropShadowPresetError)
        XCTAssertEqual(assembly.tileDropShadowPresetSnapshot, TileDropShadowPresetSnapshot())
    }
    #endif
}
