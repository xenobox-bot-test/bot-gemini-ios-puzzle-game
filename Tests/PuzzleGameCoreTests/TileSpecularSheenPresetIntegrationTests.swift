import XCTest
@testable import PuzzleGameCore

final class TileSpecularSheenPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileSpecularSheenPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileSpecularSheenPresetStore: InMemoryTileSpecularSheenPresetStore(),
            generator: SeededGenerator(seed: 10225)
        )
        XCTAssertEqual(assembly.tileSpecularSheenPresetSnapshot, TileSpecularSheenPresetSnapshot())

        XCTAssertTrue(assembly.selectTileSpecularSheenStyle(.glossy))
        XCTAssertEqual(assembly.tileSpecularSheenPresetSnapshot?.style, .glossy)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileSpecularSheenPresetSnapshot)
        XCTAssertNil(rootView.tileSpecularSheenPresetError)
        _ = rootView.body

        rootView.onSelectTileSpecularSheenStyle?(.mirror)
        XCTAssertEqual(assembly.tileSpecularSheenPresetSnapshot?.style, .mirror)

        rootView.onToggleTileSpecularSheenFollowTileValue?()
        XCTAssertFalse(assembly.tileSpecularSheenPresetSnapshot?.followTileValue ?? true)

        rootView.onToggleTileSpecularSheenSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileSpecularSheenPresetSnapshot?.softenInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileSpecularSheenPresetSnapshot, TileSpecularSheenPresetSnapshot())
        XCTAssertNil(assembly.lastTileSpecularSheenPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileSpecularSheenPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileSpecularSheenPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-specular-sheen-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_specular_sheen_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10226),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileSpecularSheenPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileSpecularSheenStyle(.off))
        XCTAssertFalse(assembly.setTileSpecularSheenFollowTileValue(false))
        XCTAssertFalse(assembly.setTileSpecularSheenSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_specular_sheen_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileSpecularSheenPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileSpecularSheenPreset?()
        XCTAssertNil(assembly.lastTileSpecularSheenPresetError)
        XCTAssertEqual(assembly.tileSpecularSheenPresetSnapshot, TileSpecularSheenPresetSnapshot())
    }
    #endif
}
