import XCTest
@testable import PuzzleGameCore

final class TileInnerTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileInnerTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileInnerTintPresetStore: InMemoryTileInnerTintPresetStore(),
            generator: SeededGenerator(seed: 10591)
        )
        XCTAssertEqual(assembly.tileInnerTintPresetSnapshot, TileInnerTintPresetSnapshot())

        XCTAssertTrue(assembly.selectTileInnerTintStyle(.cool))
        XCTAssertEqual(assembly.tileInnerTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileInnerTintPresetSnapshot)
        XCTAssertNil(rootView.tileInnerTintPresetError)
        _ = rootView.body

        rootView.onSelectTileInnerTintStyle?(.deep)
        XCTAssertEqual(assembly.tileInnerTintPresetSnapshot?.style, .deep)

        rootView.onToggleTileInnerTintBoostOnMerge?()
        XCTAssertFalse(assembly.tileInnerTintPresetSnapshot?.boostOnMerge ?? true)

        rootView.onToggleTileInnerTintSoftenInLightMode?()
        XCTAssertFalse(assembly.tileInnerTintPresetSnapshot?.softenInLightMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileInnerTintPresetSnapshot, TileInnerTintPresetSnapshot())
        XCTAssertNil(assembly.lastTileInnerTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileInnerTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileInnerTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-inner-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_inner_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10592),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileInnerTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileInnerTintStyle(.off))
        XCTAssertFalse(assembly.setTileInnerTintBoostOnMerge(false))
        XCTAssertFalse(assembly.setTileInnerTintSoftenInLightMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_inner_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileInnerTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileInnerTintPreset?()
        XCTAssertNil(assembly.lastTileInnerTintPresetError)
        XCTAssertEqual(assembly.tileInnerTintPresetSnapshot, TileInnerTintPresetSnapshot())
    }
    #endif
}
