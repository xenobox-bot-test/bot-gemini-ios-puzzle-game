import XCTest
@testable import PuzzleGameCore

final class TileCornerGlossPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileCornerGlossPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileCornerGlossPresetStore: InMemoryTileCornerGlossPresetStore(),
            generator: SeededGenerator(seed: 10191)
        )
        XCTAssertEqual(assembly.tileCornerGlossPresetSnapshot, TileCornerGlossPresetSnapshot())

        XCTAssertTrue(assembly.selectTileCornerGlossStyle(.sheen))
        XCTAssertEqual(assembly.tileCornerGlossPresetSnapshot?.style, .sheen)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileCornerGlossPresetSnapshot)
        XCTAssertNil(rootView.tileCornerGlossPresetError)
        _ = rootView.body

        rootView.onSelectTileCornerGlossStyle?(.crystal)
        XCTAssertEqual(assembly.tileCornerGlossPresetSnapshot?.style, .crystal)

        rootView.onToggleTileCornerGlossReduceInDarkMode?()
        XCTAssertFalse(assembly.tileCornerGlossPresetSnapshot?.reduceInDarkMode ?? true)

        rootView.onToggleTileCornerGlossHighlightTopCornerOnly?()
        XCTAssertFalse(assembly.tileCornerGlossPresetSnapshot?.highlightTopCornerOnly ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileCornerGlossPresetSnapshot, TileCornerGlossPresetSnapshot())
        XCTAssertNil(assembly.lastTileCornerGlossPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileCornerGlossPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileCornerGlossPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-corner-gloss-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_corner_gloss_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10192),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileCornerGlossPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileCornerGlossStyle(.off))
        XCTAssertFalse(assembly.setTileCornerGlossReduceInDarkMode(false))
        XCTAssertFalse(assembly.setTileCornerGlossHighlightTopCornerOnly(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_corner_gloss_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileCornerGlossPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileCornerGlossPreset?()
        XCTAssertNil(assembly.lastTileCornerGlossPresetError)
        XCTAssertEqual(assembly.tileCornerGlossPresetSnapshot, TileCornerGlossPresetSnapshot())
    }
    #endif
}
