import XCTest
@testable import PuzzleGameCore

final class TileHighlightRingPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileHighlightRingPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileHighlightRingPresetStore: InMemoryTileHighlightRingPresetStore(),
            generator: SeededGenerator(seed: 10281)
        )
        XCTAssertEqual(assembly.tileHighlightRingPresetSnapshot, TileHighlightRingPresetSnapshot())

        XCTAssertTrue(assembly.selectTileHighlightRingStyle(.bright))
        XCTAssertEqual(assembly.tileHighlightRingPresetSnapshot?.style, .bright)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileHighlightRingPresetSnapshot)
        XCTAssertNil(rootView.tileHighlightRingPresetError)
        _ = rootView.body

        rootView.onSelectTileHighlightRingStyle?(.pulse)
        XCTAssertEqual(assembly.tileHighlightRingPresetSnapshot?.style, .pulse)

        rootView.onToggleTileHighlightRingEmphasizeHighTiles?()
        XCTAssertFalse(assembly.tileHighlightRingPresetSnapshot?.emphasizeHighTiles ?? true)

        rootView.onToggleTileHighlightRingSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileHighlightRingPresetSnapshot?.softenInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileHighlightRingPresetSnapshot, TileHighlightRingPresetSnapshot())
        XCTAssertNil(assembly.lastTileHighlightRingPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileHighlightRingPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileHighlightRingPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.tile_highlight_ring_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_highlight_ring_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10282),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileHighlightRingPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileHighlightRingStyle(.off))
        XCTAssertFalse(assembly.setTileHighlightRingEmphasizeHighTiles(false))
        XCTAssertFalse(assembly.setTileHighlightRingSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_highlight_ring_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileHighlightRingPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileHighlightRingPreset?()
        XCTAssertNil(assembly.lastTileHighlightRingPresetError)
        XCTAssertEqual(assembly.tileHighlightRingPresetSnapshot, TileHighlightRingPresetSnapshot())
    }
    #endif
}
