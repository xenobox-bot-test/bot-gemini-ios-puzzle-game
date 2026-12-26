import XCTest
@testable import PuzzleGameCore

final class TileLeftTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileLeftTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileLeftTintPresetStore: InMemoryTileLeftTintPresetStore(),
            generator: SeededGenerator(seed: 10625)
        )
        XCTAssertEqual(assembly.tileLeftTintPresetSnapshot, TileLeftTintPresetSnapshot())

        XCTAssertTrue(assembly.selectTileLeftTintStyle(.cool))
        XCTAssertEqual(assembly.tileLeftTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileLeftTintPresetSnapshot)
        XCTAssertNil(rootView.tileLeftTintPresetError)
        _ = rootView.body

        rootView.onSelectTileLeftTintStyle?(.warm)
        XCTAssertEqual(assembly.tileLeftTintPresetSnapshot?.style, .warm)

        rootView.onToggleTileLeftTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileLeftTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleTileLeftTintMatchAccentColor?()
        XCTAssertFalse(assembly.tileLeftTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileLeftTintPresetSnapshot, TileLeftTintPresetSnapshot())
        XCTAssertNil(assembly.lastTileLeftTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileLeftTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileLeftTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_left_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10626),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileLeftTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileLeftTintStyle(.off))
        XCTAssertFalse(assembly.setTileLeftTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setTileLeftTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_left_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileLeftTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileLeftTintPreset?()
        XCTAssertNil(assembly.lastTileLeftTintPresetError)
        XCTAssertEqual(assembly.tileLeftTintPresetSnapshot, TileLeftTintPresetSnapshot())
    }
    #endif
}
