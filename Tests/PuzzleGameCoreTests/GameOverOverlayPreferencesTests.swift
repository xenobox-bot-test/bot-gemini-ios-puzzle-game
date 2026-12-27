import XCTest
@testable import PuzzleGameCore

final class GameOverOverlayPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryGameOverOverlayPreferencesStore()
        let controller = GameOverOverlayPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.density, .summaryCard)
        XCTAssertEqual(controller.snapshot.blurPercent, 35)
        XCTAssertEqual(controller.snapshot.showDelayMs, 250)
        XCTAssertTrue(controller.snapshot.showBoardSnapshot)
        XCTAssertTrue(controller.snapshot.showShareButton)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setDensity(.summaryCard))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setBlurPercent(120))
        XCTAssertEqual(controller.snapshot.blurPercent, GameOverOverlayBounds.maxBlurPercent)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setBlurPercent(-10))
        XCTAssertEqual(controller.snapshot.blurPercent, GameOverOverlayBounds.minBlurPercent)

        XCTAssertTrue(controller.setShowDelayMs(5000))
        XCTAssertEqual(controller.snapshot.showDelayMs, GameOverOverlayBounds.maxShowDelayMs)

        XCTAssertTrue(controller.setShowDelayMs(-50))
        XCTAssertEqual(controller.snapshot.showDelayMs, GameOverOverlayBounds.minShowDelayMs)
    }

    func testBlurRadiusAndExpandedMetrics() {
        let minimal = GameOverOverlayPreferencesSnapshot(density: .minimal, blurPercent: 0)
        XCTAssertEqual(minimal.effectiveBlurRadius(maxRadius: 20.0), 0.0, accuracy: 0.0001)
        XCTAssertFalse(minimal.shouldShowExpandedMetrics())

        let detailed = GameOverOverlayPreferencesSnapshot(density: .detailedStats, blurPercent: 50)
        XCTAssertEqual(detailed.effectiveBlurRadius(maxRadius: 20.0), 10.0, accuracy: 0.0001)
        XCTAssertEqual(detailed.effectiveBlurRadius(maxRadius: -4.0), 0.0, accuracy: 0.0001)
        XCTAssertEqual(detailed.effectiveBlurRadius(maxRadius: .nan), 0.0, accuracy: 0.0001)
        XCTAssertEqual(detailed.effectiveBlurRadius(maxRadius: .infinity), 0.0, accuracy: 0.0001)
        XCTAssertTrue(detailed.shouldShowExpandedMetrics())
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.gameOverOverlayPreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsGameOverOverlayPreferencesStore(defaults: defaults)
        let snapshot = GameOverOverlayPreferencesSnapshot(
            density: .detailedStats,
            blurPercent: 60,
            showDelayMs: 400,
            showBoardSnapshot: false,
            showShareButton: true
        )

        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidBlur = Data(#"{"blurPercent":95}"#.utf8)
        defaults.set(invalidBlur, forKey: UserDefaultsGameOverOverlayPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidDelay = Data(#"{"showDelayMs":2000}"#.utf8)
        defaults.set(invalidDelay, forKey: UserDefaultsGameOverOverlayPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemoryGameOverOverlayPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = GameOverOverlayPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setDensity(.minimal))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.density, .summaryCard)

        XCTAssertTrue(controller.setShowShareButton(false))
        XCTAssertNil(controller.error)
        XCTAssertFalse(controller.snapshot.showShareButton)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
