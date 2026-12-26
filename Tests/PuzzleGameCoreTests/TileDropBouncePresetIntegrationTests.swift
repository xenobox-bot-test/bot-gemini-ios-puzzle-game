import XCTest
@testable import PuzzleGameCore

final class TileDropBouncePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileDropBouncePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileDropBouncePresetStore: InMemoryTileDropBouncePresetStore(),
            generator: SeededGenerator(seed: 10251)
        )
        XCTAssertEqual(assembly.tileDropBouncePresetSnapshot, TileDropBouncePresetSnapshot())

        XCTAssertTrue(assembly.selectTileDropBounceStyle(.springy))
        XCTAssertEqual(assembly.tileDropBouncePresetSnapshot?.style, .springy)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileDropBouncePresetSnapshot)
        XCTAssertNil(rootView.tileDropBouncePresetError)
        _ = rootView.body

        rootView.onSelectTileDropBounceStyle?(.snappy)
        XCTAssertEqual(assembly.tileDropBouncePresetSnapshot?.style, .snappy)

        rootView.onToggleTileDropBounceScaleWithTileValue?()
        XCTAssertFalse(assembly.tileDropBouncePresetSnapshot?.scaleWithTileValue ?? true)

        rootView.onToggleTileDropBounceReduceInLowPowerMode?()
        XCTAssertFalse(assembly.tileDropBouncePresetSnapshot?.reduceInLowPowerMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileDropBouncePresetSnapshot, TileDropBouncePresetSnapshot())
        XCTAssertNil(assembly.lastTileDropBouncePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileDropBouncePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileDropBouncePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.tile_drop_bounce_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_drop_bounce_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10252),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileDropBouncePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileDropBounceStyle(.off))
        XCTAssertFalse(assembly.setTileDropBounceScaleWithTileValue(false))
        XCTAssertFalse(assembly.setTileDropBounceReduceInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_drop_bounce_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileDropBouncePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileDropBouncePreset?()
        XCTAssertNil(assembly.lastTileDropBouncePresetError)
        XCTAssertEqual(assembly.tileDropBouncePresetSnapshot, TileDropBouncePresetSnapshot())
    }
    #endif
}
