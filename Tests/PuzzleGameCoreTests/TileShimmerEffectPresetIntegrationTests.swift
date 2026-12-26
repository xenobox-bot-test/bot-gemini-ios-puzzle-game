import XCTest
@testable import PuzzleGameCore

final class TileShimmerEffectPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileShimmerEffectPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileShimmerEffectPresetStore: InMemoryTileShimmerEffectPresetStore(),
            generator: SeededGenerator(seed: 10147)
        )
        XCTAssertEqual(assembly.tileShimmerEffectPresetSnapshot, TileShimmerEffectPresetSnapshot())

        XCTAssertTrue(assembly.selectTileShimmerEffectStyle(.diagonal))
        XCTAssertEqual(assembly.tileShimmerEffectPresetSnapshot?.style, .diagonal)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileShimmerEffectPresetSnapshot)
        XCTAssertNil(rootView.tileShimmerEffectPresetError)
        _ = rootView.body

        rootView.onSelectTileShimmerEffectStyle?(.radiant)
        XCTAssertEqual(assembly.tileShimmerEffectPresetSnapshot?.style, .radiant)

        rootView.onToggleTileShimmerPauseForReduceMotion?()
        XCTAssertFalse(assembly.tileShimmerEffectPresetSnapshot?.pauseForReduceMotion ?? true)

        rootView.onToggleTileShimmerHighlightMergedOnly?()
        XCTAssertTrue(assembly.tileShimmerEffectPresetSnapshot?.highlightMergedOnly ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileShimmerEffectPresetSnapshot, TileShimmerEffectPresetSnapshot())
        XCTAssertNil(assembly.lastTileShimmerEffectPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileShimmerEffectPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileShimmerEffectPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-shimmer-effect-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_shimmer_effect_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10148),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileShimmerEffectPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileShimmerEffectStyle(.off))
        XCTAssertFalse(assembly.setTileShimmerPauseForReduceMotion(false))
        XCTAssertFalse(assembly.setTileShimmerHighlightMergedOnly(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_shimmer_effect_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileShimmerEffectPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileShimmerEffectPreset?()
        XCTAssertNil(assembly.lastTileShimmerEffectPresetError)
        XCTAssertEqual(assembly.tileShimmerEffectPresetSnapshot, TileShimmerEffectPresetSnapshot())
    }
    #endif
}
