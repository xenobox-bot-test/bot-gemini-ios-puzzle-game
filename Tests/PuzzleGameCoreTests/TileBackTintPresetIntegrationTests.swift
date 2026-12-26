import XCTest
@testable import PuzzleGameCore

final class TileBackTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileBackTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileBackTintPresetStore: InMemoryTileBackTintPresetStore(),
            generator: SeededGenerator(seed: 10635)
        )
        XCTAssertEqual(assembly.tileBackTintPresetSnapshot, TileBackTintPresetSnapshot())

        XCTAssertTrue(assembly.selectTileBackTintStyle(.cool))
        XCTAssertEqual(assembly.tileBackTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileBackTintPresetSnapshot)
        XCTAssertNil(rootView.tileBackTintPresetError)
        _ = rootView.body

        rootView.onSelectTileBackTintStyle?(.warm)
        XCTAssertEqual(assembly.tileBackTintPresetSnapshot?.style, .warm)

        rootView.onToggleTileBackTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileBackTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleTileBackTintMatchAccentColor?()
        XCTAssertFalse(assembly.tileBackTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileBackTintPresetSnapshot, TileBackTintPresetSnapshot())
        XCTAssertNil(assembly.lastTileBackTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileBackTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileBackTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_back_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10636),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileBackTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileBackTintStyle(.off))
        XCTAssertFalse(assembly.setTileBackTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setTileBackTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_back_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileBackTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileBackTintPreset?()
        XCTAssertNil(assembly.lastTileBackTintPresetError)
        XCTAssertEqual(assembly.tileBackTintPresetSnapshot, TileBackTintPresetSnapshot())
    }
    #endif
}
