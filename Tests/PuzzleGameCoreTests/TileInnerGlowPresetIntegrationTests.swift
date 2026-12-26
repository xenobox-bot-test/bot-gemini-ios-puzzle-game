import XCTest
@testable import PuzzleGameCore

final class TileInnerGlowPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileInnerGlowPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileInnerGlowPresetStore: InMemoryTileInnerGlowPresetStore(),
            generator: SeededGenerator(seed: 10401)
        )
        XCTAssertEqual(assembly.tileInnerGlowPresetSnapshot, TileInnerGlowPresetSnapshot())

        XCTAssertTrue(assembly.selectTileInnerGlowStyle(.warm))
        XCTAssertEqual(assembly.tileInnerGlowPresetSnapshot?.style, .warm)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileInnerGlowPresetSnapshot)
        XCTAssertNil(rootView.tileInnerGlowPresetError)
        _ = rootView.body

        rootView.onSelectTileInnerGlowStyle?(.vivid)
        XCTAssertEqual(assembly.tileInnerGlowPresetSnapshot?.style, .vivid)

        rootView.onToggleTileInnerGlowBoostOnMergeChain?()
        XCTAssertFalse(assembly.tileInnerGlowPresetSnapshot?.boostOnMergeChain ?? true)

        rootView.onToggleTileInnerGlowSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileInnerGlowPresetSnapshot?.softenInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileInnerGlowPresetSnapshot, TileInnerGlowPresetSnapshot())
        XCTAssertNil(assembly.lastTileInnerGlowPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileInnerGlowPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileInnerGlowPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.tile_inner_glow_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_inner_glow_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10402),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileInnerGlowPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileInnerGlowStyle(.off))
        XCTAssertFalse(assembly.setTileInnerGlowBoostOnMergeChain(false))
        XCTAssertFalse(assembly.setTileInnerGlowSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_inner_glow_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileInnerGlowPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileInnerGlowPreset?()
        XCTAssertNil(assembly.lastTileInnerGlowPresetError)
        XCTAssertEqual(assembly.tileInnerGlowPresetSnapshot, TileInnerGlowPresetSnapshot())
    }
    #endif
}
