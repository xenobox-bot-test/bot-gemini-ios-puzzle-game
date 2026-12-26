import XCTest
@testable import PuzzleGameCore

final class TileCornerRadiusPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileCornerRadiusPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileCornerRadiusPresetStore: InMemoryTileCornerRadiusPresetStore(),
            generator: SeededGenerator(seed: 10119)
        )
        XCTAssertEqual(assembly.tileCornerRadiusPresetSnapshot, TileCornerRadiusPresetSnapshot())

        XCTAssertTrue(assembly.selectTileCornerRadiusOption(.pill))
        XCTAssertEqual(assembly.tileCornerRadiusPresetSnapshot?.option, .pill)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileCornerRadiusPresetSnapshot)
        XCTAssertNil(rootView.tileCornerRadiusPresetError)
        _ = rootView.body

        rootView.onSelectTileCornerRadiusOption?(.crisp)
        XCTAssertEqual(assembly.tileCornerRadiusPresetSnapshot?.option, .crisp)

        rootView.onToggleTileCornerRadiusScaleWithTileSize?()
        XCTAssertFalse(assembly.tileCornerRadiusPresetSnapshot?.scaleWithTileSize ?? true)

        rootView.onToggleTileCornerRadiusMatchBoardCorner?()
        XCTAssertTrue(assembly.tileCornerRadiusPresetSnapshot?.matchBoardCorner ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileCornerRadiusPresetSnapshot, TileCornerRadiusPresetSnapshot())
        XCTAssertNil(assembly.lastTileCornerRadiusPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileCornerRadiusPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileCornerRadiusPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-corner-radius-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_corner_radius_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10120),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileCornerRadiusPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileCornerRadiusOption(.sharp))
        XCTAssertFalse(assembly.setTileCornerRadiusScaleWithTileSize(false))
        XCTAssertFalse(assembly.setTileCornerRadiusMatchBoardCorner(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_corner_radius_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileCornerRadiusPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileCornerRadiusPreset?()
        XCTAssertNil(assembly.lastTileCornerRadiusPresetError)
        XCTAssertEqual(assembly.tileCornerRadiusPresetSnapshot, TileCornerRadiusPresetSnapshot())
    }
    #endif
}
