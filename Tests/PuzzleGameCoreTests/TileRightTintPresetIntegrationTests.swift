import XCTest
@testable import PuzzleGameCore

final class TileRightTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileRightTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileRightTintPresetStore: InMemoryTileRightTintPresetStore(),
            generator: SeededGenerator(seed: 10623)
        )
        XCTAssertEqual(assembly.tileRightTintPresetSnapshot, TileRightTintPresetSnapshot())

        XCTAssertTrue(assembly.selectTileRightTintStyle(.cool))
        XCTAssertEqual(assembly.tileRightTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileRightTintPresetSnapshot)
        XCTAssertNil(rootView.tileRightTintPresetError)
        _ = rootView.body

        rootView.onSelectTileRightTintStyle?(.warm)
        XCTAssertEqual(assembly.tileRightTintPresetSnapshot?.style, .warm)

        rootView.onToggleTileRightTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileRightTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleTileRightTintMatchAccentColor?()
        XCTAssertFalse(assembly.tileRightTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileRightTintPresetSnapshot, TileRightTintPresetSnapshot())
        XCTAssertNil(assembly.lastTileRightTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileRightTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileRightTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_right_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10624),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileRightTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileRightTintStyle(.off))
        XCTAssertFalse(assembly.setTileRightTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setTileRightTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_right_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileRightTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileRightTintPreset?()
        XCTAssertNil(assembly.lastTileRightTintPresetError)
        XCTAssertEqual(assembly.tileRightTintPresetSnapshot, TileRightTintPresetSnapshot())
    }
    #endif
}
