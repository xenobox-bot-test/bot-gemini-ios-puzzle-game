import XCTest
@testable import PuzzleGameCore

final class TileCornerBorderPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileCornerBorderPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileCornerBorderPresetStore: InMemoryTileCornerBorderPresetStore(),
            generator: SeededGenerator(seed: 10217)
        )
        XCTAssertEqual(assembly.tileCornerBorderPresetSnapshot, TileCornerBorderPresetSnapshot())

        XCTAssertTrue(assembly.selectTileCornerBorderStyle(.subtle))
        XCTAssertEqual(assembly.tileCornerBorderPresetSnapshot?.style, .subtle)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileCornerBorderPresetSnapshot)
        XCTAssertNil(rootView.tileCornerBorderPresetError)
        _ = rootView.body

        rootView.onSelectTileCornerBorderStyle?(.defined)
        XCTAssertEqual(assembly.tileCornerBorderPresetSnapshot?.style, .defined)

        rootView.onToggleTileCornerBorderHighTilesOnly?()
        XCTAssertTrue(assembly.tileCornerBorderPresetSnapshot?.highTilesOnly ?? false)

        rootView.onToggleTileCornerBorderMuteInDarkMode?()
        XCTAssertFalse(assembly.tileCornerBorderPresetSnapshot?.muteInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileCornerBorderPresetSnapshot, TileCornerBorderPresetSnapshot())
        XCTAssertNil(assembly.lastTileCornerBorderPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileCornerBorderPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileCornerBorderPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-corner-border-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_corner_border_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10218),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileCornerBorderPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileCornerBorderStyle(.off))
        XCTAssertFalse(assembly.setTileCornerBorderHighTilesOnly(true))
        XCTAssertFalse(assembly.setTileCornerBorderMuteInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_corner_border_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileCornerBorderPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileCornerBorderPreset?()
        XCTAssertNil(assembly.lastTileCornerBorderPresetError)
        XCTAssertEqual(assembly.tileCornerBorderPresetSnapshot, TileCornerBorderPresetSnapshot())
    }
    #endif
}
