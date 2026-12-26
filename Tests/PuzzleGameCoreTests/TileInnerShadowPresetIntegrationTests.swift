import XCTest
@testable import PuzzleGameCore

final class TileInnerShadowPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileInnerShadowPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileInnerShadowPresetStore: InMemoryTileInnerShadowPresetStore(),
            generator: SeededGenerator(seed: 10229)
        )
        XCTAssertEqual(assembly.tileInnerShadowPresetSnapshot, TileInnerShadowPresetSnapshot())

        XCTAssertTrue(assembly.selectTileInnerShadowDepth(.medium))
        XCTAssertEqual(assembly.tileInnerShadowPresetSnapshot?.depth, .medium)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileInnerShadowPresetSnapshot)
        XCTAssertNil(rootView.tileInnerShadowPresetError)
        _ = rootView.body

        rootView.onSelectTileInnerShadowDepth?(.deep)
        XCTAssertEqual(assembly.tileInnerShadowPresetSnapshot?.depth, .deep)

        rootView.onToggleTileInnerShadowBottomEdgeOnly?()
        XCTAssertFalse(assembly.tileInnerShadowPresetSnapshot?.bottomEdgeOnly ?? true)

        rootView.onToggleTileInnerShadowSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileInnerShadowPresetSnapshot?.softenInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileInnerShadowPresetSnapshot, TileInnerShadowPresetSnapshot())
        XCTAssertNil(assembly.lastTileInnerShadowPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileInnerShadowPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileInnerShadowPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-inner-shadow-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_inner_shadow_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10230),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileInnerShadowPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileInnerShadowDepth(.off))
        XCTAssertFalse(assembly.setTileInnerShadowBottomEdgeOnly(false))
        XCTAssertFalse(assembly.setTileInnerShadowSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_inner_shadow_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileInnerShadowPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileInnerShadowPreset?()
        XCTAssertNil(assembly.lastTileInnerShadowPresetError)
        XCTAssertEqual(assembly.tileInnerShadowPresetSnapshot, TileInnerShadowPresetSnapshot())
    }
    #endif
}
