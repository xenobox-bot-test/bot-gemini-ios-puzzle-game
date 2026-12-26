import XCTest
@testable import PuzzleGameCore

final class TouchTargetSizePreferenceIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTouchTargetSizePreferenceHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            touchTargetSizePreferenceStore: InMemoryTouchTargetSizePreferenceStore(),
            generator: SeededGenerator(seed: 10051)
        )
        XCTAssertEqual(assembly.touchTargetSizePreferenceSnapshot, TouchTargetSizePreferenceSnapshot())

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.touchTargetSizePreferenceSnapshot)
        XCTAssertNil(rootView.touchTargetSizePreferenceError)
        _ = rootView.body

        rootView.onSelectTouchTargetSizeOption?(.large)
        XCTAssertEqual(assembly.touchTargetSizePreferenceSnapshot?.sizeOption, .large)

        rootView.onToggleTouchTargetExpandMargins?()
        XCTAssertTrue(assembly.touchTargetSizePreferenceSnapshot?.expandSwipeMargins ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.touchTargetSizePreferenceSnapshot, TouchTargetSizePreferenceSnapshot())
        XCTAssertNil(assembly.lastTouchTargetSizePreferenceError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TouchTargetSizePreferenceIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TouchTargetSizePreferenceIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-touch-target-size-preference".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.touch_target_size_preference.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10052),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTouchTargetSizePreferenceError, .corruptedData)

        XCTAssertFalse(assembly.selectTouchTargetSizeOption(.compact))
        XCTAssertFalse(assembly.setTouchTargetExpandSwipeMargins(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.touch_target_size_preference.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.touchTargetSizePreferenceError, .corruptedData)
        _ = rootView.body

        rootView.onResetTouchTargetSizePreference?()
        XCTAssertNil(assembly.lastTouchTargetSizePreferenceError)
        XCTAssertEqual(assembly.touchTargetSizePreferenceSnapshot, TouchTargetSizePreferenceSnapshot())
    }
    #endif
}
