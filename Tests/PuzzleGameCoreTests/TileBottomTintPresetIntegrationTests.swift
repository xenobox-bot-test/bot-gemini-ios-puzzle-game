import XCTest
@testable import PuzzleGameCore

final class TileBottomTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileBottomTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileBottomTintPresetStore: InMemoryTileBottomTintPresetStore(),
            generator: SeededGenerator(seed: 10617)
        )
        XCTAssertEqual(assembly.tileBottomTintPresetSnapshot, TileBottomTintPresetSnapshot())

        XCTAssertTrue(assembly.selectTileBottomTintStyle(.cool))
        XCTAssertEqual(assembly.tileBottomTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileBottomTintPresetSnapshot)
        XCTAssertNil(rootView.tileBottomTintPresetError)
        _ = rootView.body

        rootView.onSelectTileBottomTintStyle?(.warm)
        XCTAssertEqual(assembly.tileBottomTintPresetSnapshot?.style, .warm)

        rootView.onToggleTileBottomTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileBottomTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleTileBottomTintMatchAccentColor?()
        XCTAssertFalse(assembly.tileBottomTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileBottomTintPresetSnapshot, TileBottomTintPresetSnapshot())
        XCTAssertNil(assembly.lastTileBottomTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileBottomTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileBottomTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_bottom_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10618),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileBottomTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileBottomTintStyle(.off))
        XCTAssertFalse(assembly.setTileBottomTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setTileBottomTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_bottom_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileBottomTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileBottomTintPreset?()
        XCTAssertNil(assembly.lastTileBottomTintPresetError)
        XCTAssertEqual(assembly.tileBottomTintPresetSnapshot, TileBottomTintPresetSnapshot())
    }
    #endif
}
