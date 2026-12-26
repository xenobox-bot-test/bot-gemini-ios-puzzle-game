import XCTest
@testable import PuzzleGameCore

final class TileSubtleRimPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileSubtleRimPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileSubtleRimPresetStore: InMemoryTileSubtleRimPresetStore(),
            generator: SeededGenerator(seed: 10501)
        )
        XCTAssertEqual(assembly.tileSubtleRimPresetSnapshot, TileSubtleRimPresetSnapshot())

        XCTAssertTrue(assembly.selectTileSubtleRimStyle(.crisp))
        XCTAssertEqual(assembly.tileSubtleRimPresetSnapshot?.style, .crisp)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileSubtleRimPresetSnapshot)
        XCTAssertNil(rootView.tileSubtleRimPresetError)
        _ = rootView.body

        rootView.onSelectTileSubtleRimStyle?(.bold)
        XCTAssertEqual(assembly.tileSubtleRimPresetSnapshot?.style, .bold)

        rootView.onToggleTileSubtleRimBrightenHighTiles?()
        XCTAssertFalse(assembly.tileSubtleRimPresetSnapshot?.brightenHighTiles ?? true)

        rootView.onToggleTileSubtleRimMuteWhenPaused?()
        XCTAssertFalse(assembly.tileSubtleRimPresetSnapshot?.muteWhenPaused ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileSubtleRimPresetSnapshot, TileSubtleRimPresetSnapshot())
        XCTAssertNil(assembly.lastTileSubtleRimPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileSubtleRimPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileSubtleRimPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.tile_subtle_rim_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_subtle_rim_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10502),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileSubtleRimPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileSubtleRimStyle(.off))
        XCTAssertFalse(assembly.setTileSubtleRimBrightenHighTiles(false))
        XCTAssertFalse(assembly.setTileSubtleRimMuteWhenPaused(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_subtle_rim_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileSubtleRimPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileSubtleRimPreset?()
        XCTAssertNil(assembly.lastTileSubtleRimPresetError)
        XCTAssertEqual(assembly.tileSubtleRimPresetSnapshot, TileSubtleRimPresetSnapshot())
    }
    #endif
}
