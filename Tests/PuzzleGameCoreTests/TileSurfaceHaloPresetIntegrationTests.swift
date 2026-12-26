import XCTest
@testable import PuzzleGameCore

final class TileSurfaceHaloPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileSurfaceHaloPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileSurfaceHaloPresetStore: InMemoryTileSurfaceHaloPresetStore(),
            generator: SeededGenerator(seed: 10551)
        )
        XCTAssertEqual(assembly.tileSurfaceHaloPresetSnapshot, TileSurfaceHaloPresetSnapshot())

        XCTAssertTrue(assembly.selectTileSurfaceHaloStyle(.soft))
        XCTAssertEqual(assembly.tileSurfaceHaloPresetSnapshot?.style, .soft)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileSurfaceHaloPresetSnapshot)
        XCTAssertNil(rootView.tileSurfaceHaloPresetError)
        _ = rootView.body

        rootView.onSelectTileSurfaceHaloStyle?(.bright)
        XCTAssertEqual(assembly.tileSurfaceHaloPresetSnapshot?.style, .bright)

        rootView.onToggleTileSurfaceHaloAmplifyOnMerge?()
        XCTAssertFalse(assembly.tileSurfaceHaloPresetSnapshot?.amplifyOnMerge ?? true)

        rootView.onToggleTileSurfaceHaloSoftenInReducedMotion?()
        XCTAssertFalse(assembly.tileSurfaceHaloPresetSnapshot?.softenInReducedMotion ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileSurfaceHaloPresetSnapshot, TileSurfaceHaloPresetSnapshot())
        XCTAssertNil(assembly.lastTileSurfaceHaloPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileSurfaceHaloPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileSurfaceHaloPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-surface-halo-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_surface_halo_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10552),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileSurfaceHaloPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileSurfaceHaloStyle(.off))
        XCTAssertFalse(assembly.setTileSurfaceHaloAmplifyOnMerge(false))
        XCTAssertFalse(assembly.setTileSurfaceHaloSoftenInReducedMotion(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_surface_halo_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileSurfaceHaloPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileSurfaceHaloPreset?()
        XCTAssertNil(assembly.lastTileSurfaceHaloPresetError)
        XCTAssertEqual(assembly.tileSurfaceHaloPresetSnapshot, TileSurfaceHaloPresetSnapshot())
    }
    #endif
}
