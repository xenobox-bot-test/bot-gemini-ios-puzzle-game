import XCTest
@testable import PuzzleGameCore

final class TileFontWeightPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileFontWeightPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileFontWeightPresetStore: InMemoryTileFontWeightPresetStore(),
            generator: SeededGenerator(seed: 10125)
        )
        XCTAssertEqual(assembly.tileFontWeightPresetSnapshot, TileFontWeightPresetSnapshot())

        XCTAssertTrue(assembly.selectTileFontWeight(.black))
        XCTAssertEqual(assembly.tileFontWeightPresetSnapshot?.weight, .black)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileFontWeightPresetSnapshot)
        XCTAssertNil(rootView.tileFontWeightPresetError)
        _ = rootView.body

        rootView.onSelectTileFontWeight?(.light)
        XCTAssertEqual(assembly.tileFontWeightPresetSnapshot?.weight, .light)

        rootView.onToggleTileFontWeightAutoShrinkLargeValues?()
        XCTAssertFalse(assembly.tileFontWeightPresetSnapshot?.autoShrinkLargeValues ?? true)

        rootView.onToggleTileFontWeightTabularDigits?()
        XCTAssertFalse(assembly.tileFontWeightPresetSnapshot?.tabularDigits ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileFontWeightPresetSnapshot, TileFontWeightPresetSnapshot())
        XCTAssertNil(assembly.lastTileFontWeightPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileFontWeightPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileFontWeightPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-font-weight".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_font_weight_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10126),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileFontWeightPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileFontWeight(.regular))
        XCTAssertFalse(assembly.setTileFontWeightAutoShrinkLargeValues(false))
        XCTAssertFalse(assembly.setTileFontWeightTabularDigits(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_font_weight_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileFontWeightPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileFontWeightPreset?()
        XCTAssertNil(assembly.lastTileFontWeightPresetError)
        XCTAssertEqual(assembly.tileFontWeightPresetSnapshot, TileFontWeightPresetSnapshot())
    }
    #endif
}
