import XCTest
@testable import PuzzleGameCore

final class TileLabelFormatPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileLabelFormatPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileLabelFormatPresetStore: InMemoryTileLabelFormatPresetStore(),
            generator: SeededGenerator(seed: 10141)
        )
        XCTAssertEqual(assembly.tileLabelFormatPresetSnapshot, TileLabelFormatPresetSnapshot())

        XCTAssertTrue(assembly.selectTileLabelFormat(.compact))
        XCTAssertEqual(assembly.tileLabelFormatPresetSnapshot?.format, .compact)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileLabelFormatPresetSnapshot)
        XCTAssertNil(rootView.tileLabelFormatPresetError)
        _ = rootView.body

        rootView.onSelectTileLabelFormat?(.shortHex)
        XCTAssertEqual(assembly.tileLabelFormatPresetSnapshot?.format, .shortHex)

        rootView.onToggleTileLabelFormatUppercaseSuffix?()
        XCTAssertFalse(assembly.tileLabelFormatPresetSnapshot?.uppercaseSuffix ?? true)

        rootView.onToggleTileLabelFormatShowBasePrefix?()
        XCTAssertTrue(assembly.tileLabelFormatPresetSnapshot?.showBasePrefix ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileLabelFormatPresetSnapshot, TileLabelFormatPresetSnapshot())
        XCTAssertNil(assembly.lastTileLabelFormatPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileLabelFormatPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileLabelFormatPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-label-format-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_label_format_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10142),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileLabelFormatPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTileLabelFormat(.exponent))
        XCTAssertFalse(assembly.setTileLabelFormatUppercaseSuffix(false))
        XCTAssertFalse(assembly.setTileLabelFormatShowBasePrefix(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_label_format_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileLabelFormatPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileLabelFormatPreset?()
        XCTAssertNil(assembly.lastTileLabelFormatPresetError)
        XCTAssertEqual(assembly.tileLabelFormatPresetSnapshot, TileLabelFormatPresetSnapshot())
    }
    #endif
}
