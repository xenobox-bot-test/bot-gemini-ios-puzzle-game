import XCTest
@testable import PuzzleGameCore

final class TileLabelWeightPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileLabelWeightPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileLabelWeightPresetStore: InMemoryTileLabelWeightPresetStore(),
            generator: SeededGenerator(seed: 10177)
        )
        XCTAssertEqual(assembly.tileLabelWeightPresetSnapshot, TileLabelWeightPresetSnapshot())

        XCTAssertTrue(assembly.selectTileLabelWeight(.semibold))
        XCTAssertEqual(assembly.tileLabelWeightPresetSnapshot?.weight, .semibold)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileLabelWeightPresetSnapshot)
        XCTAssertNil(rootView.tileLabelWeightPresetError)
        _ = rootView.body

        rootView.onSelectTileLabelWeight?(.heavy)
        XCTAssertEqual(assembly.tileLabelWeightPresetSnapshot?.weight, .heavy)

        rootView.onToggleTileLabelWeightRespectLegibilitySetting?()
        XCTAssertFalse(assembly.tileLabelWeightPresetSnapshot?.respectLegibilitySetting ?? true)

        rootView.onToggleTileLabelWeightLightenHighValueTiles?()
        XCTAssertTrue(assembly.tileLabelWeightPresetSnapshot?.lightenHighValueTiles ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileLabelWeightPresetSnapshot, TileLabelWeightPresetSnapshot())
        XCTAssertNil(assembly.lastTileLabelWeightPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileLabelWeightPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileLabelWeightPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-label-weight-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_label_weight_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10178),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileLabelWeightPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileLabelWeight(.regular))
        XCTAssertFalse(assembly.setTileLabelWeightRespectLegibilitySetting(false))
        XCTAssertFalse(assembly.setTileLabelWeightLightenHighValueTiles(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_label_weight_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileLabelWeightPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileLabelWeightPreset?()
        XCTAssertNil(assembly.lastTileLabelWeightPresetError)
        XCTAssertEqual(assembly.tileLabelWeightPresetSnapshot, TileLabelWeightPresetSnapshot())
    }
    #endif
}
