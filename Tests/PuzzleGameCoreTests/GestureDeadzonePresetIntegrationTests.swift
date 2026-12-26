import XCTest
@testable import PuzzleGameCore

final class GestureDeadzonePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testGestureDeadzonePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            gestureDeadzonePresetStore: InMemoryGestureDeadzonePresetStore(),
            generator: SeededGenerator(seed: 10107)
        )
        XCTAssertEqual(assembly.gestureDeadzonePresetSnapshot, GestureDeadzonePresetSnapshot())
        XCTAssertFalse(assembly.shouldAcceptSwipe(deltaX: 15, deltaY: 0))
        XCTAssertTrue(assembly.shouldAcceptSwipe(deltaX: 25, deltaY: 0))

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.gestureDeadzonePresetSnapshot)
        XCTAssertNil(rootView.gestureDeadzonePresetError)
        _ = rootView.body

        rootView.onSelectGestureDeadzoneDistance?(32)
        XCTAssertEqual(assembly.gestureDeadzonePresetSnapshot?.minimumDistancePoints, 32)
        XCTAssertFalse(assembly.shouldAcceptSwipe(deltaX: 25, deltaY: 0))

        rootView.onToggleGestureDeadzoneDirectionalLock?()
        XCTAssertFalse(assembly.gestureDeadzonePresetSnapshot?.requireDirectionalLock ?? true)

        rootView.onToggleGestureDeadzoneIgnoreEdgeSwipes?()
        XCTAssertTrue(assembly.gestureDeadzonePresetSnapshot?.ignoreEdgeSwipes ?? false)
        XCTAssertFalse(assembly.shouldAcceptSwipe(deltaX: 40, deltaY: 0, startedNearEdge: true))

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.gestureDeadzonePresetSnapshot, GestureDeadzonePresetSnapshot())
        XCTAssertNil(assembly.lastGestureDeadzonePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("GestureDeadzonePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "GestureDeadzonePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-gesture-deadzone-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.gesture_deadzone_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10108),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastGestureDeadzonePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectGestureDeadzoneDistancePoints(48))
        XCTAssertFalse(assembly.setGestureDeadzoneDirectionalLock(false))
        XCTAssertFalse(assembly.setGestureDeadzoneIgnoreEdgeSwipes(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.gesture_deadzone_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.gestureDeadzonePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetGestureDeadzonePreset?()
        XCTAssertNil(assembly.lastGestureDeadzonePresetError)
        XCTAssertEqual(assembly.gestureDeadzonePresetSnapshot, GestureDeadzonePresetSnapshot())
    }
    #endif
}
