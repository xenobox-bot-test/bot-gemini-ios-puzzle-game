import XCTest
@testable import PuzzleGameCore

final class VictoryConfettiPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testVictoryConfettiPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            victoryConfettiPresetStore: InMemoryVictoryConfettiPresetStore(),
            generator: SeededGenerator(seed: 10133)
        )
        XCTAssertEqual(assembly.victoryConfettiPresetSnapshot, VictoryConfettiPresetSnapshot())

        XCTAssertTrue(assembly.selectVictoryConfettiStyle(.gold))
        XCTAssertEqual(assembly.victoryConfettiPresetSnapshot?.style, .gold)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.victoryConfettiPresetSnapshot)
        XCTAssertNil(rootView.victoryConfettiPresetError)
        _ = rootView.body

        rootView.onSelectVictoryConfettiStyle?(.burst)
        XCTAssertEqual(assembly.victoryConfettiPresetSnapshot?.style, .burst)

        rootView.onToggleVictoryConfettiReduceInLowPowerMode?()
        XCTAssertFalse(assembly.victoryConfettiPresetSnapshot?.reduceInLowPowerMode ?? true)

        rootView.onToggleVictoryConfettiRespectReduceMotion?()
        XCTAssertFalse(assembly.victoryConfettiPresetSnapshot?.respectReduceMotion ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.victoryConfettiPresetSnapshot, VictoryConfettiPresetSnapshot())
        XCTAssertNil(assembly.lastVictoryConfettiPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("VictoryConfettiPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "VictoryConfettiPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-victory-confetti-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.victory_confetti_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10134),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastVictoryConfettiPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectVictoryConfettiStyle(.off))
        XCTAssertFalse(assembly.setVictoryConfettiReduceInLowPowerMode(false))
        XCTAssertFalse(assembly.setVictoryConfettiRespectReduceMotion(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.victory_confetti_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.victoryConfettiPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetVictoryConfettiPreset?()
        XCTAssertNil(assembly.lastVictoryConfettiPresetError)
        XCTAssertEqual(assembly.victoryConfettiPresetSnapshot, VictoryConfettiPresetSnapshot())
    }
    #endif
}
