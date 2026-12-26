import XCTest
@testable import PuzzleGameCore

final class TileSpawnAnimationPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileSpawnAnimationPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileSpawnAnimationPresetStore: InMemoryTileSpawnAnimationPresetStore(),
            generator: SeededGenerator(seed: 10093)
        )
        XCTAssertEqual(assembly.tileSpawnAnimationPresetSnapshot, TileSpawnAnimationPresetSnapshot())

        XCTAssertTrue(assembly.selectTileSpawnAnimationStyle(.fade))
        XCTAssertEqual(assembly.tileSpawnAnimationPresetSnapshot?.style, .fade)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileSpawnAnimationPresetSnapshot)
        XCTAssertNil(rootView.tileSpawnAnimationPresetError)
        _ = rootView.body

        rootView.onSelectTileSpawnAnimationStyle?(.slideUp)
        XCTAssertEqual(assembly.tileSpawnAnimationPresetSnapshot?.style, .slideUp)

        rootView.onSelectTileSpawnAnimationDuration?(320)
        XCTAssertEqual(assembly.tileSpawnAnimationPresetSnapshot?.durationMilliseconds, 320)

        rootView.onToggleTileSpawnAnimationReduceMotion?()
        XCTAssertTrue(assembly.tileSpawnAnimationPresetSnapshot?.reduceMotionOverride ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileSpawnAnimationPresetSnapshot, TileSpawnAnimationPresetSnapshot())
        XCTAssertNil(assembly.lastTileSpawnAnimationPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileSpawnAnimationPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileSpawnAnimationPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-spawn-animation-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_spawn_animation_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10094),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileSpawnAnimationPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileSpawnAnimationStyle(.none))
        XCTAssertFalse(assembly.selectTileSpawnAnimationDurationMilliseconds(80))
        XCTAssertFalse(assembly.setTileSpawnAnimationReduceMotionOverride(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_spawn_animation_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileSpawnAnimationPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileSpawnAnimationPreset?()
        XCTAssertNil(assembly.lastTileSpawnAnimationPresetError)
        XCTAssertEqual(assembly.tileSpawnAnimationPresetSnapshot, TileSpawnAnimationPresetSnapshot())
    }
    #endif
}
