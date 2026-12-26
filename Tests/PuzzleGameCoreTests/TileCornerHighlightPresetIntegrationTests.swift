import XCTest
@testable import PuzzleGameCore

final class TileCornerHighlightPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileCornerHighlightPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileCornerHighlightPresetStore: InMemoryTileCornerHighlightPresetStore(),
            generator: SeededGenerator(seed: 10215)
        )
        XCTAssertEqual(assembly.tileCornerHighlightPresetSnapshot, TileCornerHighlightPresetSnapshot())

        XCTAssertTrue(assembly.selectTileCornerHighlightStyle(.crisp))
        XCTAssertEqual(assembly.tileCornerHighlightPresetSnapshot?.style, .crisp)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileCornerHighlightPresetSnapshot)
        XCTAssertNil(rootView.tileCornerHighlightPresetError)
        _ = rootView.body

        rootView.onSelectTileCornerHighlightStyle?(.gleaming)
        XCTAssertEqual(assembly.tileCornerHighlightPresetSnapshot?.style, .gleaming)

        rootView.onToggleTileCornerHighlightTopLeadingOnly?()
        XCTAssertFalse(assembly.tileCornerHighlightPresetSnapshot?.topLeadingOnly ?? true)

        rootView.onToggleTileCornerHighlightSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileCornerHighlightPresetSnapshot?.softenInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileCornerHighlightPresetSnapshot, TileCornerHighlightPresetSnapshot())
        XCTAssertNil(assembly.lastTileCornerHighlightPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileCornerHighlightPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileCornerHighlightPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-corner-highlight-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_corner_highlight_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10216),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileCornerHighlightPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileCornerHighlightStyle(.off))
        XCTAssertFalse(assembly.setTileCornerHighlightTopLeadingOnly(false))
        XCTAssertFalse(assembly.setTileCornerHighlightSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_corner_highlight_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileCornerHighlightPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileCornerHighlightPreset?()
        XCTAssertNil(assembly.lastTileCornerHighlightPresetError)
        XCTAssertEqual(assembly.tileCornerHighlightPresetSnapshot, TileCornerHighlightPresetSnapshot())
    }
    #endif
}
