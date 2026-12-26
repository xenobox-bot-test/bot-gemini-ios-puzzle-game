import XCTest
@testable import PuzzleGameCore

final class TileCenterTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileCenterTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileCenterTintPresetStore: InMemoryTileCenterTintPresetStore(),
            generator: SeededGenerator(seed: 10629)
        )
        XCTAssertEqual(assembly.tileCenterTintPresetSnapshot, TileCenterTintPresetSnapshot())

        XCTAssertTrue(assembly.selectTileCenterTintStyle(.cool))
        XCTAssertEqual(assembly.tileCenterTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileCenterTintPresetSnapshot)
        XCTAssertNil(rootView.tileCenterTintPresetError)
        _ = rootView.body

        rootView.onSelectTileCenterTintStyle?(.warm)
        XCTAssertEqual(assembly.tileCenterTintPresetSnapshot?.style, .warm)

        rootView.onToggleTileCenterTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileCenterTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleTileCenterTintMatchAccentColor?()
        XCTAssertFalse(assembly.tileCenterTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileCenterTintPresetSnapshot, TileCenterTintPresetSnapshot())
        XCTAssertNil(assembly.lastTileCenterTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileCenterTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileCenterTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_center_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10630),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileCenterTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileCenterTintStyle(.off))
        XCTAssertFalse(assembly.setTileCenterTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setTileCenterTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_center_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileCenterTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileCenterTintPreset?()
        XCTAssertNil(assembly.lastTileCenterTintPresetError)
        XCTAssertEqual(assembly.tileCenterTintPresetSnapshot, TileCenterTintPresetSnapshot())
    }
    #endif
}
