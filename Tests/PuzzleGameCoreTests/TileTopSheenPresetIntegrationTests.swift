import XCTest
@testable import PuzzleGameCore

final class TileTopSheenPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileTopSheenPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileTopSheenPresetStore: InMemoryTileTopSheenPresetStore(),
            generator: SeededGenerator(seed: 10571)
        )
        XCTAssertEqual(assembly.tileTopSheenPresetSnapshot, TileTopSheenPresetSnapshot())

        XCTAssertTrue(assembly.selectTileTopSheenStyle(.glossy))
        XCTAssertEqual(assembly.tileTopSheenPresetSnapshot?.style, .glossy)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileTopSheenPresetSnapshot)
        XCTAssertNil(rootView.tileTopSheenPresetError)
        _ = rootView.body

        rootView.onSelectTileTopSheenStyle?(.crisp)
        XCTAssertEqual(assembly.tileTopSheenPresetSnapshot?.style, .crisp)

        rootView.onToggleTileTopSheenTiltWithDeviceAngle?()
        XCTAssertFalse(assembly.tileTopSheenPresetSnapshot?.tiltWithDeviceAngle ?? true)

        rootView.onToggleTileTopSheenSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileTopSheenPresetSnapshot?.softenInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileTopSheenPresetSnapshot, TileTopSheenPresetSnapshot())
        XCTAssertNil(assembly.lastTileTopSheenPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileTopSheenPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileTopSheenPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-top-sheen-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_top_sheen_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10572),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileTopSheenPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileTopSheenStyle(.off))
        XCTAssertFalse(assembly.setTileTopSheenTiltWithDeviceAngle(false))
        XCTAssertFalse(assembly.setTileTopSheenSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_top_sheen_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileTopSheenPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileTopSheenPreset?()
        XCTAssertNil(assembly.lastTileTopSheenPresetError)
        XCTAssertEqual(assembly.tileTopSheenPresetSnapshot, TileTopSheenPresetSnapshot())
    }
    #endif
}
