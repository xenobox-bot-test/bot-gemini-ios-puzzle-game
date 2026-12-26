import XCTest
@testable import PuzzleGameCore

final class TileEdgeHighlightPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileEdgeHighlightPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileEdgeHighlightPresetStore: InMemoryTileEdgeHighlightPresetStore(),
            generator: SeededGenerator(seed: 10195)
        )
        XCTAssertEqual(assembly.tileEdgeHighlightPresetSnapshot, TileEdgeHighlightPresetSnapshot())

        XCTAssertTrue(assembly.selectTileEdgeHighlightStyle(.crisp))
        XCTAssertEqual(assembly.tileEdgeHighlightPresetSnapshot?.style, .crisp)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileEdgeHighlightPresetSnapshot)
        XCTAssertNil(rootView.tileEdgeHighlightPresetError)
        _ = rootView.body

        rootView.onSelectTileEdgeHighlightStyle?(.rimLit)
        XCTAssertEqual(assembly.tileEdgeHighlightPresetSnapshot?.style, .rimLit)

        rootView.onToggleTileEdgeHighlightDimInDarkMode?()
        XCTAssertFalse(assembly.tileEdgeHighlightPresetSnapshot?.dimInDarkMode ?? true)

        rootView.onToggleTileEdgeHighlightTopAndLeadingOnly?()
        XCTAssertFalse(assembly.tileEdgeHighlightPresetSnapshot?.topAndLeadingOnly ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileEdgeHighlightPresetSnapshot, TileEdgeHighlightPresetSnapshot())
        XCTAssertNil(assembly.lastTileEdgeHighlightPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileEdgeHighlightPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileEdgeHighlightPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-edge-highlight-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_edge_highlight_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10196),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileEdgeHighlightPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileEdgeHighlightStyle(.off))
        XCTAssertFalse(assembly.setTileEdgeHighlightDimInDarkMode(false))
        XCTAssertFalse(assembly.setTileEdgeHighlightTopAndLeadingOnly(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_edge_highlight_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileEdgeHighlightPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileEdgeHighlightPreset?()
        XCTAssertNil(assembly.lastTileEdgeHighlightPresetError)
        XCTAssertEqual(assembly.tileEdgeHighlightPresetSnapshot, TileEdgeHighlightPresetSnapshot())
    }
    #endif
}
