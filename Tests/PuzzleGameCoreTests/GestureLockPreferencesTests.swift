import XCTest
@testable import PuzzleGameCore

final class GestureLockPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryGestureLockPreferencesStore()
        let controller = GestureLockPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertTrue(controller.snapshot.edgeGestureProtectionEnabled)
        XCTAssertTrue(controller.snapshot.lockOrientationDuringMatch)
        XCTAssertEqual(controller.snapshot.diagonalToleranceDegrees, 30)
        XCTAssertEqual(controller.snapshot.minimumSwipeHoldMilliseconds, 40)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setEdgeGestureProtectionEnabled(true))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setDiagonalToleranceDegrees(90))
        XCTAssertEqual(controller.snapshot.diagonalToleranceDegrees, GestureLockBounds.maxDiagonalToleranceDegrees)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setDiagonalToleranceDegrees(5))
        XCTAssertEqual(controller.snapshot.diagonalToleranceDegrees, GestureLockBounds.minDiagonalToleranceDegrees)

        XCTAssertTrue(controller.setMinimumSwipeHoldMilliseconds(500))
        XCTAssertEqual(controller.snapshot.minimumSwipeHoldMilliseconds, GestureLockBounds.maxSwipeHoldMilliseconds)

        XCTAssertTrue(controller.setMinimumSwipeHoldMilliseconds(-20))
        XCTAssertEqual(controller.snapshot.minimumSwipeHoldMilliseconds, GestureLockBounds.minSwipeHoldMilliseconds)
    }

    func testSwipeAcceptanceEvaluation() {
        let snapshot = GestureLockPreferencesSnapshot(
            edgeGestureProtectionEnabled: true,
            lockOrientationDuringMatch: true,
            diagonalToleranceDegrees: 25,
            minimumSwipeHoldMilliseconds: 50
        )

        XCTAssertTrue(snapshot.isWithinAxisTolerance(deviationFromAxisDegrees: 0))
        XCTAssertTrue(snapshot.isWithinAxisTolerance(deviationFromAxisDegrees: 25))
        XCTAssertFalse(snapshot.isWithinAxisTolerance(deviationFromAxisDegrees: 26))
        XCTAssertFalse(snapshot.isWithinAxisTolerance(deviationFromAxisDegrees: -1))
        XCTAssertFalse(snapshot.isWithinAxisTolerance(deviationFromAxisDegrees: .nan))

        XCTAssertTrue(snapshot.shouldAcceptSwipe(deviationFromAxisDegrees: 20, holdMilliseconds: 50))
        XCTAssertFalse(snapshot.shouldAcceptSwipe(deviationFromAxisDegrees: 20, holdMilliseconds: 49))
        XCTAssertFalse(snapshot.shouldAcceptSwipe(deviationFromAxisDegrees: 30, holdMilliseconds: 100))
    }

    func testUserDefaultsRoundTripAndCorruptedBoundsDecoding() throws {
        let suiteName = "GestureLockPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "gestureLock.test"
        let store = UserDefaultsGestureLockPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = GestureLockPreferencesSnapshot(
            edgeGestureProtectionEnabled: false,
            lockOrientationDuringMatch: false,
            diagonalToleranceDegrees: 20,
            minimumSwipeHoldMilliseconds: 80
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidToleranceJSON = """
        {"edgeGestureProtectionEnabled":true,"lockOrientationDuringMatch":true,"diagonalToleranceDegrees":60,"minimumSwipeHoldMilliseconds":40}
        """.data(using: .utf8)
        defaults.set(invalidToleranceJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case GestureLockPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }

        let invalidHoldJSON = """
        {"edgeGestureProtectionEnabled":true,"lockOrientationDuringMatch":true,"diagonalToleranceDegrees":30,"minimumSwipeHoldMilliseconds":400}
        """.data(using: .utf8)
        defaults.set(invalidHoldJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case GestureLockPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryGestureLockPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = GestureLockPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setLockOrientationDuringMatch(false))
        XCTAssertTrue(controller.snapshot.lockOrientationDuringMatch)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
