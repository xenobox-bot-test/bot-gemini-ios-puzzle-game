import XCTest
@testable import PuzzleGameCore

final class TileFrostTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileFrostTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileFrostTintPresetStore: InMemoryTileFrostTintPresetStore(),
            generator: SeededGenerator(seed: 10341)
        )
        XCTAssertEqual(assembly.tileFrostTintPresetSnapshot, TileFrostTintPresetSnapshot())

        XCTAssertTrue(assembly.selectTileFrostTintStyle(.frosted))
        XCTAssertEqual(assembly.tileFrostTintPresetSnapshot?.style, .frosted)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileFrostTintPresetSnapshot)
        XCTAssertNil(rootView.tileFrostTintPresetError)
        _ = rootView.body

        rootView.onSelectTileFrostTintStyle?(.glazed)
        XCTAssertEqual(assembly.tileFrostTintPresetSnapshot?.style, .glazed)

        rootView.onToggleTileFrostTintEmphasizeHighTiles?()
        XCTAssertFalse(assembly.tileFrostTintPresetSnapshot?.emphasizeHighTiles ?? true)

        rootView.onToggleTileFrostTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileFrostTintPresetSnapshot?.softenInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileFrostTintPresetSnapshot, TileFrostTintPresetSnapshot())
        XCTAssertNil(assembly.lastTileFrostTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileFrostTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileFrostTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.tile_frost_tint_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_frost_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10342),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileFrostTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileFrostTintStyle(.off))
        XCTAssertFalse(assembly.setTileFrostTintEmphasizeHighTiles(false))
        XCTAssertFalse(assembly.setTileFrostTintSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_frost_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileFrostTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileFrostTintPreset?()
        XCTAssertNil(assembly.lastTileFrostTintPresetError)
        XCTAssertEqual(assembly.tileFrostTintPresetSnapshot, TileFrostTintPresetSnapshot())
    }
    #endif
}
