import XCTest
@testable import PuzzleGameCore

final class TileBaseTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileBaseTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileBaseTintPresetStore: InMemoryTileBaseTintPresetStore(),
            generator: SeededGenerator(seed: 10639)
        )
        XCTAssertEqual(assembly.tileBaseTintPresetSnapshot, TileBaseTintPresetSnapshot())

        XCTAssertTrue(assembly.selectTileBaseTintStyle(.cool))
        XCTAssertEqual(assembly.tileBaseTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileBaseTintPresetSnapshot)
        XCTAssertNil(rootView.tileBaseTintPresetError)
        _ = rootView.body

        rootView.onSelectTileBaseTintStyle?(.warm)
        XCTAssertEqual(assembly.tileBaseTintPresetSnapshot?.style, .warm)

        rootView.onToggleTileBaseTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileBaseTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleTileBaseTintMatchAccentColor?()
        XCTAssertFalse(assembly.tileBaseTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileBaseTintPresetSnapshot, TileBaseTintPresetSnapshot())
        XCTAssertNil(assembly.lastTileBaseTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileBaseTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileBaseTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_base_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10640),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileBaseTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileBaseTintStyle(.off))
        XCTAssertFalse(assembly.setTileBaseTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setTileBaseTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_base_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileBaseTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileBaseTintPreset?()
        XCTAssertNil(assembly.lastTileBaseTintPresetError)
        XCTAssertEqual(assembly.tileBaseTintPresetSnapshot, TileBaseTintPresetSnapshot())
    }
    #endif
}
