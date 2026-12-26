import XCTest
@testable import PuzzleGameCore

final class TileSoftGlowPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileSoftGlowPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileSoftGlowPresetStore: InMemoryTileSoftGlowPresetStore(),
            generator: SeededGenerator(seed: 10561)
        )
        XCTAssertEqual(assembly.tileSoftGlowPresetSnapshot, TileSoftGlowPresetSnapshot())

        XCTAssertTrue(assembly.selectTileSoftGlowStyle(.mellow))
        XCTAssertEqual(assembly.tileSoftGlowPresetSnapshot?.style, .mellow)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileSoftGlowPresetSnapshot)
        XCTAssertNil(rootView.tileSoftGlowPresetError)
        _ = rootView.body

        rootView.onSelectTileSoftGlowStyle?(.warm)
        XCTAssertEqual(assembly.tileSoftGlowPresetSnapshot?.style, .warm)

        rootView.onToggleTileSoftGlowBoostOnHighTile?()
        XCTAssertFalse(assembly.tileSoftGlowPresetSnapshot?.boostOnHighTile ?? true)

        rootView.onToggleTileSoftGlowSoftenInNightMode?()
        XCTAssertFalse(assembly.tileSoftGlowPresetSnapshot?.softenInNightMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileSoftGlowPresetSnapshot, TileSoftGlowPresetSnapshot())
        XCTAssertNil(assembly.lastTileSoftGlowPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileSoftGlowPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileSoftGlowPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-soft-glow-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_soft_glow_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10562),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileSoftGlowPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileSoftGlowStyle(.off))
        XCTAssertFalse(assembly.setTileSoftGlowBoostOnHighTile(false))
        XCTAssertFalse(assembly.setTileSoftGlowSoftenInNightMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_soft_glow_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileSoftGlowPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileSoftGlowPreset?()
        XCTAssertNil(assembly.lastTileSoftGlowPresetError)
        XCTAssertEqual(assembly.tileSoftGlowPresetSnapshot, TileSoftGlowPresetSnapshot())
    }
    #endif
}
