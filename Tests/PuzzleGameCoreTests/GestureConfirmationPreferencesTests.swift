import XCTest
@testable import PuzzleGameCore

final class GestureConfirmationPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryGestureConfirmationPreferencesStore()
        let controller = GestureConfirmationPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertTrue(controller.snapshot.confirmRestart)
        XCTAssertTrue(controller.snapshot.confirmQuitToMenu)
        XCTAssertEqual(controller.snapshot.minimumScoreForConfirm, 250)
        XCTAssertEqual(controller.snapshot.holdToConfirmSeconds, 0.6, accuracy: 0.001)
        XCTAssertTrue(controller.snapshot.confirmClearHistory)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setConfirmRestart(true))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setMinimumScoreForConfirm(-10))
        XCTAssertEqual(controller.snapshot.minimumScoreForConfirm, 0)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setHoldToConfirmSeconds(5.0))
        XCTAssertEqual(controller.snapshot.holdToConfirmSeconds, GestureConfirmationBounds.maxHoldSeconds, accuracy: 0.001)
        XCTAssertTrue(controller.setHoldToConfirmSeconds(.nan))
        XCTAssertEqual(controller.snapshot.holdToConfirmSeconds, 0.6, accuracy: 0.001)
    }

    func testRequiresConfirmationAndHoldCheck() {
        let profile = GestureConfirmationPreferencesSnapshot(
            confirmRestart: true,
            confirmQuitToMenu: false,
            minimumScoreForConfirm: 500,
            holdToConfirmSeconds: 0.8,
            confirmClearHistory: true
        )
        XCTAssertFalse(profile.requiresConfirmation(for: .restartGame, currentScore: 499))
        XCTAssertTrue(profile.requiresConfirmation(for: .restartGame, currentScore: 500))
        XCTAssertFalse(profile.requiresConfirmation(for: .quitToMenu, currentScore: 2_000))
        XCTAssertTrue(profile.requiresConfirmation(for: .clearHistory, currentScore: 0))

        XCTAssertFalse(profile.isHoldSatisfied(heldSeconds: -1.0))
        XCTAssertFalse(profile.isHoldSatisfied(heldSeconds: .nan))
        XCTAssertFalse(profile.isHoldSatisfied(heldSeconds: 0.79))
        XCTAssertTrue(profile.isHoldSatisfied(heldSeconds: 0.8))
    }

    func testUserDefaultsRoundTripAndCorruptedHoldDecoding() throws {
        let suiteName = "GestureConfirmationPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "gestureConfirmation.test"
        let store = UserDefaultsGestureConfirmationPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = GestureConfirmationPreferencesSnapshot(
            confirmRestart: false,
            confirmQuitToMenu: true,
            minimumScoreForConfirm: 1_000,
            holdToConfirmSeconds: 1.2,
            confirmClearHistory: false
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"confirmRestart":true,"confirmQuitToMenu":true,"minimumScoreForConfirm":250,"holdToConfirmSeconds":3.5,"confirmClearHistory":true}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case GestureConfirmationPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryGestureConfirmationPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = GestureConfirmationPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setConfirmClearHistory(false))
        XCTAssertTrue(controller.snapshot.confirmClearHistory)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
