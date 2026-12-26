import XCTest
@testable import PuzzleGameCore

final class TileGlossAnglePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileGlossAnglePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileGlossAnglePresetStore: InMemoryTileGlossAnglePresetStore(),
            generator: SeededGenerator(seed: 10203)
        )
        XCTAssertEqual(assembly.tileGlossAnglePresetSnapshot, TileGlossAnglePresetSnapshot())

        XCTAssertTrue(assembly.selectTileGlossAngle(.topDown))
        XCTAssertEqual(assembly.tileGlossAnglePresetSnapshot?.angle, .topDown)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileGlossAnglePresetSnapshot)
        XCTAssertNil(rootView.tileGlossAnglePresetError)
        _ = rootView.body

        rootView.onSelectTileGlossAngle?(.diagonalLeft)
        XCTAssertEqual(assembly.tileGlossAnglePresetSnapshot?.angle, .diagonalLeft)

        rootView.onToggleTileGlossAngleSoftInDarkMode?()
        XCTAssertFalse(assembly.tileGlossAnglePresetSnapshot?.softInDarkMode ?? true)

        rootView.onToggleTileGlossAngleHighTilesOnly?()
        XCTAssertTrue(assembly.tileGlossAnglePresetSnapshot?.highTilesOnly ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileGlossAnglePresetSnapshot, TileGlossAnglePresetSnapshot())
        XCTAssertNil(assembly.lastTileGlossAnglePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileGlossAnglePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileGlossAnglePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-gloss-angle-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_gloss_angle_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10204),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileGlossAnglePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileGlossAngle(.none))
        XCTAssertFalse(assembly.setTileGlossAngleSoftInDarkMode(false))
        XCTAssertFalse(assembly.setTileGlossAngleHighTilesOnly(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_gloss_angle_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileGlossAnglePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileGlossAnglePreset?()
        XCTAssertNil(assembly.lastTileGlossAnglePresetError)
        XCTAssertEqual(assembly.tileGlossAnglePresetSnapshot, TileGlossAnglePresetSnapshot())
    }
    #endif
}
