import XCTest
@testable import PuzzleGameCore

final class TileSatinSheenPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileSatinSheenPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileSatinSheenPresetStore: InMemoryTileSatinSheenPresetStore(),
            generator: SeededGenerator(seed: 10381)
        )
        XCTAssertEqual(assembly.tileSatinSheenPresetSnapshot, TileSatinSheenPresetSnapshot())

        XCTAssertTrue(assembly.selectTileSatinSheenStyle(.silky))
        XCTAssertEqual(assembly.tileSatinSheenPresetSnapshot?.style, .silky)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileSatinSheenPresetSnapshot)
        XCTAssertNil(rootView.tileSatinSheenPresetError)
        _ = rootView.body

        rootView.onSelectTileSatinSheenStyle?(.luminous)
        XCTAssertEqual(assembly.tileSatinSheenPresetSnapshot?.style, .luminous)

        rootView.onToggleTileSatinSheenBoostOnHighTiles?()
        XCTAssertFalse(assembly.tileSatinSheenPresetSnapshot?.boostOnHighTiles ?? true)

        rootView.onToggleTileSatinSheenMuteInReducedMotion?()
        XCTAssertFalse(assembly.tileSatinSheenPresetSnapshot?.muteInReducedMotion ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileSatinSheenPresetSnapshot, TileSatinSheenPresetSnapshot())
        XCTAssertNil(assembly.lastTileSatinSheenPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileSatinSheenPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileSatinSheenPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.tile_satin_sheen_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_satin_sheen_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10382),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileSatinSheenPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileSatinSheenStyle(.off))
        XCTAssertFalse(assembly.setTileSatinSheenBoostOnHighTiles(false))
        XCTAssertFalse(assembly.setTileSatinSheenMuteInReducedMotion(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_satin_sheen_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileSatinSheenPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileSatinSheenPreset?()
        XCTAssertNil(assembly.lastTileSatinSheenPresetError)
        XCTAssertEqual(assembly.tileSatinSheenPresetSnapshot, TileSatinSheenPresetSnapshot())
    }
    #endif
}
