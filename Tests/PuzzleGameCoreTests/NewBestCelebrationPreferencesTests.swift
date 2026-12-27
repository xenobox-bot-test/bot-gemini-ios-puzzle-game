import XCTest
@testable import PuzzleGameCore

final class NewBestCelebrationPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryNewBestCelebrationPreferencesStore()
        let controller = NewBestCelebrationPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.timing, .liveAndGameOver)
        XCTAssertEqual(controller.snapshot.style, .goldenGlow)
        XCTAssertEqual(controller.snapshot.bannerDurationSeconds, 3)
        XCTAssertEqual(controller.snapshot.minPreviousBestThreshold, 100)
        XCTAssertTrue(controller.snapshot.playHapticPulse)
        XCTAssertFalse(controller.snapshot.dimBoardDuringCelebration)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setTiming(.liveAndGameOver))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setBannerDurationSeconds(99))
        XCTAssertEqual(controller.snapshot.bannerDurationSeconds, NewBestCelebrationBounds.maxBannerDurationSeconds)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setBannerDurationSeconds(0))
        XCTAssertEqual(controller.snapshot.bannerDurationSeconds, NewBestCelebrationBounds.minBannerDurationSeconds)

        XCTAssertTrue(controller.setMinPreviousBestThreshold(500_000))
        XCTAssertEqual(controller.snapshot.minPreviousBestThreshold, NewBestCelebrationBounds.maxPreviousBestThreshold)

        XCTAssertTrue(controller.setMinPreviousBestThreshold(-50))
        XCTAssertEqual(controller.snapshot.minPreviousBestThreshold, NewBestCelebrationBounds.minPreviousBestThreshold)
    }

    func testShouldCelebrateMatrix() {
        let off = NewBestCelebrationPreferencesSnapshot(timing: .off)
        XCTAssertFalse(off.shouldCelebrate(previousBest: 500, currentScore: 600, isGameOver: true))

        let gameOverOnly = NewBestCelebrationPreferencesSnapshot(
            timing: .onGameOver,
            minPreviousBestThreshold: 200
        )
        XCTAssertFalse(gameOverOnly.shouldCelebrate(previousBest: 500, currentScore: 600, isGameOver: false))
        XCTAssertTrue(gameOverOnly.shouldCelebrate(previousBest: 500, currentScore: 600, isGameOver: true))
        XCTAssertFalse(gameOverOnly.shouldCelebrate(previousBest: 100, currentScore: 600, isGameOver: true))
        XCTAssertFalse(gameOverOnly.shouldCelebrate(previousBest: 500, currentScore: 500, isGameOver: true))

        let live = NewBestCelebrationPreferencesSnapshot(
            timing: .liveAndGameOver,
            minPreviousBestThreshold: 0
        )
        XCTAssertTrue(live.shouldCelebrate(previousBest: 0, currentScore: 10, isGameOver: false))
        XCTAssertTrue(live.shouldCelebrate(previousBest: 0, currentScore: 10, isGameOver: true))
        XCTAssertFalse(live.shouldCelebrate(previousBest: 20, currentScore: 10, isGameOver: true))
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.newBestCelebrationPreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsNewBestCelebrationPreferencesStore(defaults: defaults)
        let snapshot = NewBestCelebrationPreferencesSnapshot(
            timing: .onGameOver,
            style: .fullConfetti,
            bannerDurationSeconds: 5,
            minPreviousBestThreshold: 1200,
            playHapticPulse: false,
            dimBoardDuringCelebration: true
        )

        XCTAssertEqual(store.save(snapshot), .success(()))
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidDuration = Data(#"{"bannerDurationSeconds":20}"#.utf8)
        defaults.set(invalidDuration, forKey: UserDefaultsNewBestCelebrationPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidThreshold = Data(#"{"minPreviousBestThreshold":200000}"#.utf8)
        defaults.set(invalidThreshold, forKey: UserDefaultsNewBestCelebrationPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertEqual(store.clear(), .success(()))
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemoryNewBestCelebrationPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = NewBestCelebrationPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setStyle(.fullConfetti))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.style, .goldenGlow)

        XCTAssertTrue(controller.setDimBoardDuringCelebration(true))
        XCTAssertNil(controller.error)
        XCTAssertTrue(controller.snapshot.dimBoardDuringCelebration)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
