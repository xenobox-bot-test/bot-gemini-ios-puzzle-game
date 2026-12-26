import XCTest
@testable import PuzzleGameCore

final class MoveCounterStylePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testMoveCounterStylePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            moveCounterStylePresetStore: InMemoryMoveCounterStylePresetStore(),
            generator: SeededGenerator(seed: 10157)
        )
        XCTAssertEqual(assembly.moveCounterStylePresetSnapshot, MoveCounterStylePresetSnapshot())

        XCTAssertTrue(assembly.selectMoveCounterStyle(.pill))
        XCTAssertEqual(assembly.moveCounterStylePresetSnapshot?.style, .pill)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.moveCounterStylePresetSnapshot)
        XCTAssertNil(rootView.moveCounterStylePresetError)
        _ = rootView.body

        rootView.onSelectMoveCounterStyle?(.progress)
        XCTAssertEqual(assembly.moveCounterStylePresetSnapshot?.style, .progress)

        rootView.onToggleMoveCounterShowMovesPerMinute?()
        XCTAssertTrue(assembly.moveCounterStylePresetSnapshot?.showMovesPerMinute ?? false)

        rootView.onToggleMoveCounterHighlightLowMoves?()
        XCTAssertFalse(assembly.moveCounterStylePresetSnapshot?.highlightLowMoves ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.moveCounterStylePresetSnapshot, MoveCounterStylePresetSnapshot())
        XCTAssertNil(assembly.lastMoveCounterStylePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("MoveCounterStylePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "MoveCounterStylePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-move-counter-style-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.move_counter_style_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10158),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastMoveCounterStylePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectMoveCounterStyle(.hidden))
        XCTAssertFalse(assembly.setMoveCounterShowMovesPerMinute(true))
        XCTAssertFalse(assembly.setMoveCounterHighlightLowMoves(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.move_counter_style_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.moveCounterStylePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetMoveCounterStylePreset?()
        XCTAssertNil(assembly.lastMoveCounterStylePresetError)
        XCTAssertEqual(assembly.moveCounterStylePresetSnapshot, MoveCounterStylePresetSnapshot())
    }
    #endif
}
