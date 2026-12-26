import XCTest
@testable import PuzzleGameCore

final class TileMergePulsePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileMergePulsePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileMergePulsePresetStore: InMemoryTileMergePulsePresetStore(),
            generator: SeededGenerator(seed: 10169)
        )
        XCTAssertEqual(assembly.tileMergePulsePresetSnapshot, TileMergePulsePresetSnapshot())

        XCTAssertTrue(assembly.selectTileMergePulseStyle(.gentle))
        XCTAssertEqual(assembly.tileMergePulsePresetSnapshot?.style, .gentle)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileMergePulsePresetSnapshot)
        XCTAssertNil(rootView.tileMergePulsePresetError)
        _ = rootView.body

        rootView.onSelectTileMergePulseStyle?(.bold)
        XCTAssertEqual(assembly.tileMergePulsePresetSnapshot?.style, .bold)

        rootView.onToggleTileMergePulseRespectReduceMotion?()
        XCTAssertFalse(assembly.tileMergePulsePresetSnapshot?.respectReduceMotion ?? true)

        rootView.onToggleTileMergePulseEmphasizeHighValueMerges?()
        XCTAssertFalse(assembly.tileMergePulsePresetSnapshot?.emphasizeHighValueMerges ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileMergePulsePresetSnapshot, TileMergePulsePresetSnapshot())
        XCTAssertNil(assembly.lastTileMergePulsePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileMergePulsePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileMergePulsePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-merge-pulse-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_merge_pulse_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10170),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileMergePulsePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileMergePulseStyle(.off))
        XCTAssertFalse(assembly.setTileMergePulseRespectReduceMotion(false))
        XCTAssertFalse(assembly.setTileMergePulseEmphasizeHighValueMerges(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_merge_pulse_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileMergePulsePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileMergePulsePreset?()
        XCTAssertNil(assembly.lastTileMergePulsePresetError)
        XCTAssertEqual(assembly.tileMergePulsePresetSnapshot, TileMergePulsePresetSnapshot())
    }
    #endif
}
