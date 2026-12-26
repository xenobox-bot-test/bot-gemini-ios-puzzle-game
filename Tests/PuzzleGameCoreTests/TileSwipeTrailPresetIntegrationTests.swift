import XCTest
@testable import PuzzleGameCore

final class TileSwipeTrailPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileSwipeTrailPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileSwipeTrailPresetStore: InMemoryTileSwipeTrailPresetStore(),
            generator: SeededGenerator(seed: 10167)
        )
        XCTAssertEqual(assembly.tileSwipeTrailPresetSnapshot, TileSwipeTrailPresetSnapshot())

        XCTAssertTrue(assembly.selectTileSwipeTrailStyle(.streak))
        XCTAssertEqual(assembly.tileSwipeTrailPresetSnapshot?.style, .streak)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileSwipeTrailPresetSnapshot)
        XCTAssertNil(rootView.tileSwipeTrailPresetError)
        _ = rootView.body

        rootView.onSelectTileSwipeTrailStyle?(.comet)
        XCTAssertEqual(assembly.tileSwipeTrailPresetSnapshot?.style, .comet)

        rootView.onToggleTileSwipeTrailRespectReduceMotion?()
        XCTAssertFalse(assembly.tileSwipeTrailPresetSnapshot?.respectReduceMotion ?? true)

        rootView.onToggleTileSwipeTrailFadeOnMerge?()
        XCTAssertFalse(assembly.tileSwipeTrailPresetSnapshot?.fadeOnMerge ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileSwipeTrailPresetSnapshot, TileSwipeTrailPresetSnapshot())
        XCTAssertNil(assembly.lastTileSwipeTrailPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileSwipeTrailPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileSwipeTrailPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-swipe-trail-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_swipe_trail_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10168),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileSwipeTrailPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileSwipeTrailStyle(.off))
        XCTAssertFalse(assembly.setTileSwipeTrailRespectReduceMotion(false))
        XCTAssertFalse(assembly.setTileSwipeTrailFadeOnMerge(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_swipe_trail_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileSwipeTrailPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileSwipeTrailPreset?()
        XCTAssertNil(assembly.lastTileSwipeTrailPresetError)
        XCTAssertEqual(assembly.tileSwipeTrailPresetSnapshot, TileSwipeTrailPresetSnapshot())
    }
    #endif
}
