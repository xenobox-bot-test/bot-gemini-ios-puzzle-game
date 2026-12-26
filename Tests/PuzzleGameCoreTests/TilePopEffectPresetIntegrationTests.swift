import XCTest
@testable import PuzzleGameCore

final class TilePopEffectPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTilePopEffectPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tilePopEffectPresetStore: InMemoryTilePopEffectPresetStore(),
            generator: SeededGenerator(seed: 10131)
        )
        XCTAssertEqual(assembly.tilePopEffectPresetSnapshot, TilePopEffectPresetSnapshot())

        XCTAssertTrue(assembly.selectTilePopEffect(.bounce))
        XCTAssertEqual(assembly.tilePopEffectPresetSnapshot?.effect, .bounce)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tilePopEffectPresetSnapshot)
        XCTAssertNil(rootView.tilePopEffectPresetError)
        _ = rootView.body

        rootView.onSelectTilePopEffect?(.elastic)
        XCTAssertEqual(assembly.tilePopEffectPresetSnapshot?.effect, .elastic)

        rootView.onToggleTilePopEffectScaleWithCombo?()
        XCTAssertFalse(assembly.tilePopEffectPresetSnapshot?.scaleWithCombo ?? true)

        rootView.onToggleTilePopEffectRespectReduceMotion?()
        XCTAssertFalse(assembly.tilePopEffectPresetSnapshot?.respectReduceMotion ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tilePopEffectPresetSnapshot, TilePopEffectPresetSnapshot())
        XCTAssertNil(assembly.lastTilePopEffectPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TilePopEffectPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TilePopEffectPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-pop-effect-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_pop_effect_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10132),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTilePopEffectPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTilePopEffect(.none))
        XCTAssertFalse(assembly.setTilePopEffectScaleWithCombo(false))
        XCTAssertFalse(assembly.setTilePopEffectRespectReduceMotion(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_pop_effect_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tilePopEffectPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTilePopEffectPreset?()
        XCTAssertNil(assembly.lastTilePopEffectPresetError)
        XCTAssertEqual(assembly.tilePopEffectPresetSnapshot, TilePopEffectPresetSnapshot())
    }
    #endif
}
