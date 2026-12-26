import XCTest
@testable import PuzzleGameCore

final class TileBevelEdgePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileBevelEdgePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileBevelEdgePresetStore: InMemoryTileBevelEdgePresetStore(),
            generator: SeededGenerator(seed: 10261)
        )
        XCTAssertEqual(assembly.tileBevelEdgePresetSnapshot, TileBevelEdgePresetSnapshot())

        XCTAssertTrue(assembly.selectTileBevelEdgeStyle(.rounded))
        XCTAssertEqual(assembly.tileBevelEdgePresetSnapshot?.style, .rounded)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileBevelEdgePresetSnapshot)
        XCTAssertNil(rootView.tileBevelEdgePresetError)
        _ = rootView.body

        rootView.onSelectTileBevelEdgeStyle?(.sculpted)
        XCTAssertEqual(assembly.tileBevelEdgePresetSnapshot?.style, .sculpted)

        rootView.onToggleTileBevelEdgeHighlightTopEdge?()
        XCTAssertFalse(assembly.tileBevelEdgePresetSnapshot?.highlightTopEdge ?? true)

        rootView.onToggleTileBevelEdgeSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileBevelEdgePresetSnapshot?.softenInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileBevelEdgePresetSnapshot, TileBevelEdgePresetSnapshot())
        XCTAssertNil(assembly.lastTileBevelEdgePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileBevelEdgePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileBevelEdgePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.tile_bevel_edge_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_bevel_edge_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10262),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileBevelEdgePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileBevelEdgeStyle(.off))
        XCTAssertFalse(assembly.setTileBevelEdgeHighlightTopEdge(false))
        XCTAssertFalse(assembly.setTileBevelEdgeSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_bevel_edge_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileBevelEdgePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileBevelEdgePreset?()
        XCTAssertNil(assembly.lastTileBevelEdgePresetError)
        XCTAssertEqual(assembly.tileBevelEdgePresetSnapshot, TileBevelEdgePresetSnapshot())
    }
    #endif
}
