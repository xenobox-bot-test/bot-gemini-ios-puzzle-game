import XCTest
@testable import PuzzleGameCore

final class TileTopTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileTopTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileTopTintPresetStore: InMemoryTileTopTintPresetStore(),
            generator: SeededGenerator(seed: 10613)
        )
        XCTAssertEqual(assembly.tileTopTintPresetSnapshot, TileTopTintPresetSnapshot())

        XCTAssertTrue(assembly.selectTileTopTintStyle(.cool))
        XCTAssertEqual(assembly.tileTopTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileTopTintPresetSnapshot)
        XCTAssertNil(rootView.tileTopTintPresetError)
        _ = rootView.body

        rootView.onSelectTileTopTintStyle?(.warm)
        XCTAssertEqual(assembly.tileTopTintPresetSnapshot?.style, .warm)

        rootView.onToggleTileTopTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileTopTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleTileTopTintMatchAccentColor?()
        XCTAssertFalse(assembly.tileTopTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileTopTintPresetSnapshot, TileTopTintPresetSnapshot())
        XCTAssertNil(assembly.lastTileTopTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileTopTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileTopTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_top_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10614),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileTopTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileTopTintStyle(.off))
        XCTAssertFalse(assembly.setTileTopTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setTileTopTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_top_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileTopTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileTopTintPreset?()
        XCTAssertNil(assembly.lastTileTopTintPresetError)
        XCTAssertEqual(assembly.tileTopTintPresetSnapshot, TileTopTintPresetSnapshot())
    }
    #endif
}
