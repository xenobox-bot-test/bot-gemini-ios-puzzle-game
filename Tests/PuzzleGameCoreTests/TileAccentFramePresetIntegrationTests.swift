import XCTest
@testable import PuzzleGameCore

final class TileAccentFramePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileAccentFramePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileAccentFramePresetStore: InMemoryTileAccentFramePresetStore(),
            generator: SeededGenerator(seed: 10311)
        )
        XCTAssertEqual(assembly.tileAccentFramePresetSnapshot, TileAccentFramePresetSnapshot())

        XCTAssertTrue(assembly.selectTileAccentFrameStyle(.bold))
        XCTAssertEqual(assembly.tileAccentFramePresetSnapshot?.style, .bold)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileAccentFramePresetSnapshot)
        XCTAssertNil(rootView.tileAccentFramePresetError)
        _ = rootView.body

        rootView.onSelectTileAccentFrameStyle?(.doubleLine)
        XCTAssertEqual(assembly.tileAccentFramePresetSnapshot?.style, .doubleLine)

        rootView.onToggleTileAccentFrameEmphasizeHighTiles?()
        XCTAssertFalse(assembly.tileAccentFramePresetSnapshot?.emphasizeHighTiles ?? true)

        rootView.onToggleTileAccentFrameSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileAccentFramePresetSnapshot?.softenInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileAccentFramePresetSnapshot, TileAccentFramePresetSnapshot())
        XCTAssertNil(assembly.lastTileAccentFramePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileAccentFramePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileAccentFramePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.tile_accent_frame_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_accent_frame_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10312),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileAccentFramePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileAccentFrameStyle(.off))
        XCTAssertFalse(assembly.setTileAccentFrameEmphasizeHighTiles(false))
        XCTAssertFalse(assembly.setTileAccentFrameSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_accent_frame_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileAccentFramePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileAccentFramePreset?()
        XCTAssertNil(assembly.lastTileAccentFramePresetError)
        XCTAssertEqual(assembly.tileAccentFramePresetSnapshot, TileAccentFramePresetSnapshot())
    }
    #endif
}
