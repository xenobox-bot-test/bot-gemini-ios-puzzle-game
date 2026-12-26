import XCTest
@testable import PuzzleGameCore

final class TileBorderGlowPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileBorderGlowPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileBorderGlowPresetStore: InMemoryTileBorderGlowPresetStore(),
            generator: SeededGenerator(seed: 10185)
        )
        XCTAssertEqual(assembly.tileBorderGlowPresetSnapshot, TileBorderGlowPresetSnapshot())

        XCTAssertTrue(assembly.selectTileBorderGlowLevel(.vibrant))
        XCTAssertEqual(assembly.tileBorderGlowPresetSnapshot?.level, .vibrant)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileBorderGlowPresetSnapshot)
        XCTAssertNil(rootView.tileBorderGlowPresetError)
        _ = rootView.body

        rootView.onSelectTileBorderGlowLevel?(.radiant)
        XCTAssertEqual(assembly.tileBorderGlowPresetSnapshot?.level, .radiant)

        rootView.onToggleTileBorderGlowOnlyHighValueTiles?()
        XCTAssertFalse(assembly.tileBorderGlowPresetSnapshot?.onlyHighValueTiles ?? true)

        rootView.onToggleTileBorderGlowPulseOnMerge?()
        XCTAssertTrue(assembly.tileBorderGlowPresetSnapshot?.pulseOnMerge ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileBorderGlowPresetSnapshot, TileBorderGlowPresetSnapshot())
        XCTAssertNil(assembly.lastTileBorderGlowPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileBorderGlowPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileBorderGlowPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-border-glow-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_border_glow_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10186),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileBorderGlowPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileBorderGlowLevel(.off))
        XCTAssertFalse(assembly.setTileBorderGlowOnlyHighValueTiles(false))
        XCTAssertFalse(assembly.setTileBorderGlowPulseOnMerge(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_border_glow_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileBorderGlowPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileBorderGlowPreset?()
        XCTAssertNil(assembly.lastTileBorderGlowPresetError)
        XCTAssertEqual(assembly.tileBorderGlowPresetSnapshot, TileBorderGlowPresetSnapshot())
    }
    #endif
}
