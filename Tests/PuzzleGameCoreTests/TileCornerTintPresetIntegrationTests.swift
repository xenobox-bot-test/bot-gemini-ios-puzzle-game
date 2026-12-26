import XCTest
@testable import PuzzleGameCore

final class TileCornerTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileCornerTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileCornerTintPresetStore: InMemoryTileCornerTintPresetStore(),
            generator: SeededGenerator(seed: 10461)
        )
        XCTAssertEqual(assembly.tileCornerTintPresetSnapshot, TileCornerTintPresetSnapshot())

        XCTAssertTrue(assembly.selectTileCornerTintStyle(.balanced))
        XCTAssertEqual(assembly.tileCornerTintPresetSnapshot?.style, .balanced)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileCornerTintPresetSnapshot)
        XCTAssertNil(rootView.tileCornerTintPresetError)
        _ = rootView.body

        rootView.onSelectTileCornerTintStyle?(.vivid)
        XCTAssertEqual(assembly.tileCornerTintPresetSnapshot?.style, .vivid)

        rootView.onToggleTileCornerTintAccentHighTiles?()
        XCTAssertFalse(assembly.tileCornerTintPresetSnapshot?.accentHighTiles ?? true)

        rootView.onToggleTileCornerTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileCornerTintPresetSnapshot?.softenInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileCornerTintPresetSnapshot, TileCornerTintPresetSnapshot())
        XCTAssertNil(assembly.lastTileCornerTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileCornerTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileCornerTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.tile_corner_tint_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_corner_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10462),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileCornerTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileCornerTintStyle(.off))
        XCTAssertFalse(assembly.setTileCornerTintAccentHighTiles(false))
        XCTAssertFalse(assembly.setTileCornerTintSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_corner_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileCornerTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileCornerTintPreset?()
        XCTAssertNil(assembly.lastTileCornerTintPresetError)
        XCTAssertEqual(assembly.tileCornerTintPresetSnapshot, TileCornerTintPresetSnapshot())
    }
    #endif
}
