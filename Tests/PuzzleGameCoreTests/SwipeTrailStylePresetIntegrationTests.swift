import XCTest
@testable import PuzzleGameCore

final class SwipeTrailStylePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testSwipeTrailStylePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            swipeTrailStylePresetStore: InMemorySwipeTrailStylePresetStore(),
            generator: SeededGenerator(seed: 10127)
        )
        XCTAssertEqual(assembly.swipeTrailStylePresetSnapshot, SwipeTrailStylePresetSnapshot())

        XCTAssertTrue(assembly.selectSwipeTrailStyle(.spark))
        XCTAssertEqual(assembly.swipeTrailStylePresetSnapshot?.style, .spark)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.swipeTrailStylePresetSnapshot)
        XCTAssertNil(rootView.swipeTrailStylePresetError)
        _ = rootView.body

        rootView.onSelectSwipeTrailStyle?(.ribbon)
        XCTAssertEqual(assembly.swipeTrailStylePresetSnapshot?.style, .ribbon)

        rootView.onToggleSwipeTrailScaleWithVelocity?()
        XCTAssertFalse(assembly.swipeTrailStylePresetSnapshot?.scaleWithVelocity ?? true)

        rootView.onToggleSwipeTrailFadeOnRelease?()
        XCTAssertFalse(assembly.swipeTrailStylePresetSnapshot?.fadeOnRelease ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.swipeTrailStylePresetSnapshot, SwipeTrailStylePresetSnapshot())
        XCTAssertNil(assembly.lastSwipeTrailStylePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("SwipeTrailStylePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "SwipeTrailStylePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-swipe-trail-style-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.swipe_trail_style_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10128),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastSwipeTrailStylePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectSwipeTrailStyle(.off))
        XCTAssertFalse(assembly.setSwipeTrailScaleWithVelocity(false))
        XCTAssertFalse(assembly.setSwipeTrailFadeOnRelease(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.swipe_trail_style_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.swipeTrailStylePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetSwipeTrailStylePreset?()
        XCTAssertNil(assembly.lastSwipeTrailStylePresetError)
        XCTAssertEqual(assembly.swipeTrailStylePresetSnapshot, SwipeTrailStylePresetSnapshot())
    }
    #endif
}
