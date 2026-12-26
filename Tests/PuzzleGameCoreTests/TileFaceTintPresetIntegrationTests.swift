import XCTest
@testable import PuzzleGameCore

final class TileFaceTintPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileFaceTintPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileFaceTintPresetStore: InMemoryTileFaceTintPresetStore(),
            generator: SeededGenerator(seed: 10603)
        )
        XCTAssertEqual(assembly.tileFaceTintPresetSnapshot, TileFaceTintPresetSnapshot())

        XCTAssertTrue(assembly.selectTileFaceTintStyle(.cool))
        XCTAssertEqual(assembly.tileFaceTintPresetSnapshot?.style, .cool)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileFaceTintPresetSnapshot)
        XCTAssertNil(rootView.tileFaceTintPresetError)
        _ = rootView.body

        rootView.onSelectTileFaceTintStyle?(.warm)
        XCTAssertEqual(assembly.tileFaceTintPresetSnapshot?.style, .warm)

        rootView.onToggleTileFaceTintSoftenInDarkMode?()
        XCTAssertFalse(assembly.tileFaceTintPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleTileFaceTintMatchAccentColor?()
        XCTAssertFalse(assembly.tileFaceTintPresetSnapshot?.matchAccentColor ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileFaceTintPresetSnapshot, TileFaceTintPresetSnapshot())
        XCTAssertNil(assembly.lastTileFaceTintPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileFaceTintPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileFaceTintPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-tint-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_face_tint_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10604),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileFaceTintPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileFaceTintStyle(.off))
        XCTAssertFalse(assembly.setTileFaceTintSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setTileFaceTintMatchAccentColor(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_face_tint_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileFaceTintPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileFaceTintPreset?()
        XCTAssertNil(assembly.lastTileFaceTintPresetError)
        XCTAssertEqual(assembly.tileFaceTintPresetSnapshot, TileFaceTintPresetSnapshot())
    }
    #endif
}
