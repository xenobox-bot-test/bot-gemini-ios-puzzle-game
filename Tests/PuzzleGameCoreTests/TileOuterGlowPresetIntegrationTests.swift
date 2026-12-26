import XCTest
@testable import PuzzleGameCore

final class TileOuterGlowPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileOuterGlowPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileOuterGlowPresetStore: InMemoryTileOuterGlowPresetStore(),
            generator: SeededGenerator(seed: 10361)
        )
        XCTAssertEqual(assembly.tileOuterGlowPresetSnapshot, TileOuterGlowPresetSnapshot())

        XCTAssertTrue(assembly.selectTileOuterGlowStyle(.radiant))
        XCTAssertEqual(assembly.tileOuterGlowPresetSnapshot?.style, .radiant)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileOuterGlowPresetSnapshot)
        XCTAssertNil(rootView.tileOuterGlowPresetError)
        _ = rootView.body

        rootView.onSelectTileOuterGlowStyle?(.intense)
        XCTAssertEqual(assembly.tileOuterGlowPresetSnapshot?.style, .intense)

        rootView.onToggleTileOuterGlowEmphasizeHighTiles?()
        XCTAssertFalse(assembly.tileOuterGlowPresetSnapshot?.emphasizeHighTiles ?? true)

        rootView.onToggleTileOuterGlowSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileOuterGlowPresetSnapshot?.softenInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileOuterGlowPresetSnapshot, TileOuterGlowPresetSnapshot())
        XCTAssertNil(assembly.lastTileOuterGlowPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileOuterGlowPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileOuterGlowPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.tile_outer_glow_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_outer_glow_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10362),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileOuterGlowPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileOuterGlowStyle(.off))
        XCTAssertFalse(assembly.setTileOuterGlowEmphasizeHighTiles(false))
        XCTAssertFalse(assembly.setTileOuterGlowSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_outer_glow_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileOuterGlowPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileOuterGlowPreset?()
        XCTAssertNil(assembly.lastTileOuterGlowPresetError)
        XCTAssertEqual(assembly.tileOuterGlowPresetSnapshot, TileOuterGlowPresetSnapshot())
    }
    #endif
}
