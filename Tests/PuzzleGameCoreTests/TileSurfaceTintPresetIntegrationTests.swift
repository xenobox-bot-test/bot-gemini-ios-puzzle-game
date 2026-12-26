import XCTest
@testable import PuzzleGameCore

final class TileSurfaceTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileSurfaceTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileSurfaceTintPresetStore: InMemoryTileSurfaceTintPresetStore(),
            generator: SeededGenerator(seed: 10643)
        )
        XCTAssertEqual(assembly.tileSurfaceTintPresetSnapshot, TileSurfaceTintPresetSnapshot())

        XCTAssertTrue(assembly.selectTileSurfaceTintStyle(.cool))
        XCTAssertEqual(assembly.tileSurfaceTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileSurfaceTintPresetSnapshot)
        XCTAssertNil(rootView.tileSurfaceTintPresetError)
        _ = rootView.body

        rootView.onSelectTileSurfaceTintStyle?(.warm)
        XCTAssertEqual(assembly.tileSurfaceTintPresetSnapshot?.style, .warm)

        rootView.onToggleTileSurfaceTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileSurfaceTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleTileSurfaceTintMatchAccentColor?()
        XCTAssertFalse(assembly.tileSurfaceTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileSurfaceTintPresetSnapshot, TileSurfaceTintPresetSnapshot())
        XCTAssertNil(assembly.lastTileSurfaceTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileSurfaceTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileSurfaceTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_surface_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10644),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileSurfaceTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileSurfaceTintStyle(.off))
        XCTAssertFalse(assembly.setTileSurfaceTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setTileSurfaceTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_surface_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileSurfaceTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileSurfaceTintPreset?()
        XCTAssertNil(assembly.lastTileSurfaceTintPresetError)
        XCTAssertEqual(assembly.tileSurfaceTintPresetSnapshot, TileSurfaceTintPresetSnapshot())
    }
    #endif
}
