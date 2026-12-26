import XCTest
@testable import PuzzleGameCore

final class TileEdgeTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileEdgeTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileEdgeTintPresetStore: InMemoryTileEdgeTintPresetStore(),
            generator: SeededGenerator(seed: 10607)
        )
        XCTAssertEqual(assembly.tileEdgeTintPresetSnapshot, TileEdgeTintPresetSnapshot())

        XCTAssertTrue(assembly.selectTileEdgeTintStyle(.cool))
        XCTAssertEqual(assembly.tileEdgeTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileEdgeTintPresetSnapshot)
        XCTAssertNil(rootView.tileEdgeTintPresetError)
        _ = rootView.body

        rootView.onSelectTileEdgeTintStyle?(.warm)
        XCTAssertEqual(assembly.tileEdgeTintPresetSnapshot?.style, .warm)

        rootView.onToggleTileEdgeTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileEdgeTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleTileEdgeTintMatchAccentColor?()
        XCTAssertFalse(assembly.tileEdgeTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileEdgeTintPresetSnapshot, TileEdgeTintPresetSnapshot())
        XCTAssertNil(assembly.lastTileEdgeTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileEdgeTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileEdgeTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_edge_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10608),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileEdgeTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileEdgeTintStyle(.off))
        XCTAssertFalse(assembly.setTileEdgeTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setTileEdgeTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_edge_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileEdgeTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileEdgeTintPreset?()
        XCTAssertNil(assembly.lastTileEdgeTintPresetError)
        XCTAssertEqual(assembly.tileEdgeTintPresetSnapshot, TileEdgeTintPresetSnapshot())
    }
    #endif
}
