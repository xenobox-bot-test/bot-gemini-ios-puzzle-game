import XCTest
@testable import PuzzleGameCore

final class AutoSaveIntervalPreferenceIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testAutoSaveIntervalPreferenceHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            autoSaveIntervalPreferenceStore: InMemoryAutoSaveIntervalPreferenceStore(),
            generator: SeededGenerator(seed: 10071)
        )
        XCTAssertEqual(assembly.autoSaveIntervalPreferenceSnapshot, AutoSaveIntervalPreferenceSnapshot())

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.autoSaveIntervalPreferenceSnapshot)
        XCTAssertNil(rootView.autoSaveIntervalPreferenceError)
        _ = rootView.body

        rootView.onSelectAutoSaveInterval?(.every15Seconds)
        XCTAssertEqual(assembly.autoSaveIntervalPreferenceSnapshot?.interval, .every15Seconds)

        rootView.onToggleAutoSaveOnBackground?()
        XCTAssertFalse(assembly.autoSaveIntervalPreferenceSnapshot?.saveOnBackground ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.autoSaveIntervalPreferenceSnapshot, AutoSaveIntervalPreferenceSnapshot())
        XCTAssertNil(assembly.lastAutoSaveIntervalPreferenceError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("AutoSaveIntervalPreferenceIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "AutoSaveIntervalPreferenceIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-auto-save-interval".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.auto_save_interval_preference.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10072),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastAutoSaveIntervalPreferenceError, .corruptedData)

        XCTAssertFalse(assembly.selectAutoSaveInterval(.manual))
        XCTAssertFalse(assembly.setAutoSaveOnBackground(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.auto_save_interval_preference.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.autoSaveIntervalPreferenceError, .corruptedData)
        _ = rootView.body

        rootView.onResetAutoSaveIntervalPreference?()
        XCTAssertNil(assembly.lastAutoSaveIntervalPreferenceError)
        XCTAssertEqual(assembly.autoSaveIntervalPreferenceSnapshot, AutoSaveIntervalPreferenceSnapshot())
    }
    #endif
}
