import XCTest
@testable import PuzzleGameCore

final class TurnHintDelayPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTurnHintDelayPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            turnHintDelayPresetStore: InMemoryTurnHintDelayPresetStore(),
            generator: SeededGenerator(seed: 10139)
        )
        XCTAssertEqual(assembly.turnHintDelayPresetSnapshot, TurnHintDelayPresetSnapshot())

        XCTAssertTrue(assembly.selectTurnHintDelayPreset(.fast))
        XCTAssertEqual(assembly.turnHintDelayPresetSnapshot?.preset, .fast)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.turnHintDelayPresetSnapshot)
        XCTAssertNil(rootView.turnHintDelayPresetError)
        _ = rootView.body

        rootView.onSelectTurnHintDelayPreset?(.relaxed)
        XCTAssertEqual(assembly.turnHintDelayPresetSnapshot?.preset, .relaxed)

        rootView.onToggleTurnHintDelayShortenForBeginners?()
        XCTAssertFalse(assembly.turnHintDelayPresetSnapshot?.shortenForBeginners ?? true)

        rootView.onToggleTurnHintDelayPauseWhenIdleOverLimit?()
        XCTAssertFalse(assembly.turnHintDelayPresetSnapshot?.pauseWhenIdleOverLimit ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.turnHintDelayPresetSnapshot, TurnHintDelayPresetSnapshot())
        XCTAssertNil(assembly.lastTurnHintDelayPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TurnHintDelayPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TurnHintDelayPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-turn-hint-delay-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.turn_hint_delay_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10140),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTurnHintDelayPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectTurnHintDelayPreset(.off))
        XCTAssertFalse(assembly.setTurnHintDelayShortenForBeginners(false))
        XCTAssertFalse(assembly.setTurnHintDelayPauseWhenIdleOverLimit(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.turn_hint_delay_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.turnHintDelayPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetTurnHintDelayPreset?()
        XCTAssertNil(assembly.lastTurnHintDelayPresetError)
        XCTAssertEqual(assembly.turnHintDelayPresetSnapshot, TurnHintDelayPresetSnapshot())
    }
    #endif
}
