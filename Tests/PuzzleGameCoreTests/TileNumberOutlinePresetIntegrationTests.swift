import XCTest
@testable import PuzzleGameCore

final class TileNumberOutlinePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileNumberOutlinePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileNumberOutlinePresetStore: InMemoryTileNumberOutlinePresetStore(),
            generator: SeededGenerator(seed: 10199)
        )
        XCTAssertEqual(assembly.tileNumberOutlinePresetSnapshot, TileNumberOutlinePresetSnapshot())

        XCTAssertTrue(assembly.selectTileNumberOutlineWidth(.medium))
        XCTAssertEqual(assembly.tileNumberOutlinePresetSnapshot?.width, .medium)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileNumberOutlinePresetSnapshot)
        XCTAssertNil(rootView.tileNumberOutlinePresetError)
        _ = rootView.body

        rootView.onSelectTileNumberOutlineWidth?(.thick)
        XCTAssertEqual(assembly.tileNumberOutlinePresetSnapshot?.width, .thick)

        rootView.onToggleTileNumberOutlineHighContrastOnly?()
        XCTAssertFalse(assembly.tileNumberOutlinePresetSnapshot?.highContrastOnly ?? true)

        rootView.onToggleTileNumberOutlineDarkModeBoost?()
        XCTAssertTrue(assembly.tileNumberOutlinePresetSnapshot?.darkModeBoost ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileNumberOutlinePresetSnapshot, TileNumberOutlinePresetSnapshot())
        XCTAssertNil(assembly.lastTileNumberOutlinePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileNumberOutlinePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileNumberOutlinePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-number-outline-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_number_outline_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10200),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileNumberOutlinePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileNumberOutlineWidth(.none))
        XCTAssertFalse(assembly.setTileNumberOutlineHighContrastOnly(false))
        XCTAssertFalse(assembly.setTileNumberOutlineDarkModeBoost(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_number_outline_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileNumberOutlinePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileNumberOutlinePreset?()
        XCTAssertNil(assembly.lastTileNumberOutlinePresetError)
        XCTAssertEqual(assembly.tileNumberOutlinePresetSnapshot, TileNumberOutlinePresetSnapshot())
    }
    #endif
}
