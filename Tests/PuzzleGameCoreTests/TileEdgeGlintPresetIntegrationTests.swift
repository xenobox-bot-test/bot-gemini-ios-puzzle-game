import XCTest
@testable import PuzzleGameCore

final class TileEdgeGlintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileEdgeGlintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileEdgeGlintPresetStore: InMemoryTileEdgeGlintPresetStore(),
            generator: SeededGenerator(seed: 10441)
        )
        XCTAssertEqual(assembly.tileEdgeGlintPresetSnapshot, TileEdgeGlintPresetSnapshot())

        XCTAssertTrue(assembly.selectTileEdgeGlintStyle(.crisp))
        XCTAssertEqual(assembly.tileEdgeGlintPresetSnapshot?.style, .crisp)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileEdgeGlintPresetSnapshot)
        XCTAssertNil(rootView.tileEdgeGlintPresetError)
        _ = rootView.body

        rootView.onSelectTileEdgeGlintStyle?(.spark)
        XCTAssertEqual(assembly.tileEdgeGlintPresetSnapshot?.style, .spark)

        rootView.onToggleTileEdgeGlintBoostOnHighTiles?()
        XCTAssertFalse(assembly.tileEdgeGlintPresetSnapshot?.boostOnHighTiles ?? true)

        rootView.onToggleTileEdgeGlintMuteInReducedMotion?()
        XCTAssertFalse(assembly.tileEdgeGlintPresetSnapshot?.muteInReducedMotion ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileEdgeGlintPresetSnapshot, TileEdgeGlintPresetSnapshot())
        XCTAssertNil(assembly.lastTileEdgeGlintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileEdgeGlintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileEdgeGlintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.tile_edge_glint_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_edge_glint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10442),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileEdgeGlintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileEdgeGlintStyle(.off))
        XCTAssertFalse(assembly.setTileEdgeGlintBoostOnHighTiles(false))
        XCTAssertFalse(assembly.setTileEdgeGlintMuteInReducedMotion(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_edge_glint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileEdgeGlintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileEdgeGlintPreset?()
        XCTAssertNil(assembly.lastTileEdgeGlintPresetError)
        XCTAssertEqual(assembly.tileEdgeGlintPresetSnapshot, TileEdgeGlintPresetSnapshot())
    }
    #endif
}
