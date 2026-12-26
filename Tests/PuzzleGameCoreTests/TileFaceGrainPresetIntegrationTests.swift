import XCTest
@testable import PuzzleGameCore

final class TileFaceGrainPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileFaceGrainPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileFaceGrainPresetStore: InMemoryTileFaceGrainPresetStore(),
            generator: SeededGenerator(seed: 10481)
        )
        XCTAssertEqual(assembly.tileFaceGrainPresetSnapshot, TileFaceGrainPresetSnapshot())

        XCTAssertTrue(assembly.selectTileFaceGrainStyle(.textured))
        XCTAssertEqual(assembly.tileFaceGrainPresetSnapshot?.style, .textured)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileFaceGrainPresetSnapshot)
        XCTAssertNil(rootView.tileFaceGrainPresetError)
        _ = rootView.body

        rootView.onSelectTileFaceGrainStyle?(.coarse)
        XCTAssertEqual(assembly.tileFaceGrainPresetSnapshot?.style, .coarse)

        rootView.onToggleTileFaceGrainDeepenOnWarmTheme?()
        XCTAssertFalse(assembly.tileFaceGrainPresetSnapshot?.deepenOnWarmTheme ?? true)

        rootView.onToggleTileFaceGrainReduceInLowPowerMode?()
        XCTAssertFalse(assembly.tileFaceGrainPresetSnapshot?.reduceInLowPowerMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileFaceGrainPresetSnapshot, TileFaceGrainPresetSnapshot())
        XCTAssertNil(assembly.lastTileFaceGrainPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileFaceGrainPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileFaceGrainPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.tile_face_grain_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_face_grain_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10482),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileFaceGrainPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileFaceGrainStyle(.off))
        XCTAssertFalse(assembly.setTileFaceGrainDeepenOnWarmTheme(false))
        XCTAssertFalse(assembly.setTileFaceGrainReduceInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_face_grain_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileFaceGrainPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileFaceGrainPreset?()
        XCTAssertNil(assembly.lastTileFaceGrainPresetError)
        XCTAssertEqual(assembly.tileFaceGrainPresetSnapshot, TileFaceGrainPresetSnapshot())
    }
    #endif
}
