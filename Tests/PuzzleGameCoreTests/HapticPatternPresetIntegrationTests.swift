import XCTest
@testable import PuzzleGameCore

final class HapticPatternPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testHapticPatternPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            hapticPatternPresetStore: InMemoryHapticPatternPresetStore(),
            generator: SeededGenerator(seed: 10103)
        )
        XCTAssertEqual(assembly.hapticPatternPresetSnapshot, HapticPatternPresetSnapshot())

        XCTAssertTrue(assembly.selectHapticPatternProfile(.punchy))
        XCTAssertEqual(assembly.hapticPatternPresetSnapshot?.profile, .punchy)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.hapticPatternPresetSnapshot)
        XCTAssertNil(rootView.hapticPatternPresetError)
        _ = rootView.body

        rootView.onSelectHapticPatternProfile?(.soft)
        XCTAssertEqual(assembly.hapticPatternPresetSnapshot?.profile, .soft)

        rootView.onToggleHapticPatternMerge?()
        XCTAssertFalse(assembly.hapticPatternPresetSnapshot?.vibrateOnMerge ?? true)

        rootView.onToggleHapticPatternBoundaryBump?()
        XCTAssertTrue(assembly.hapticPatternPresetSnapshot?.vibrateOnBoundaryBump ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.hapticPatternPresetSnapshot, HapticPatternPresetSnapshot())
        XCTAssertNil(assembly.lastHapticPatternPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("HapticPatternPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "HapticPatternPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-haptic-pattern-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.haptic_pattern_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10104),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastHapticPatternPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectHapticPatternProfile(.off))
        XCTAssertFalse(assembly.setHapticPatternVibrateOnMerge(false))
        XCTAssertFalse(assembly.setHapticPatternVibrateOnBoundaryBump(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.haptic_pattern_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.hapticPatternPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetHapticPatternPreset?()
        XCTAssertNil(assembly.lastHapticPatternPresetError)
        XCTAssertEqual(assembly.hapticPatternPresetSnapshot, HapticPatternPresetSnapshot())
    }
    #endif
}
