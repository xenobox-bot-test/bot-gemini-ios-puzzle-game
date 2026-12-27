import XCTest
@testable import PuzzleGameCore

final class SwipeDeadzonePreferencesTests: XCTestCase {
    func testSnapshotClampingAndFiniteSwipeEvaluation() {
        let clamped = SwipeDeadzonePreferencesSnapshot(
            isEnabled: true,
            profile: .strict,
            distancePoints: 200,
            diagonalToleranceDegrees: 1,
            ignoreEdgeStarts: false
        )
        XCTAssertEqual(clamped.distancePoints, SwipeDeadzoneBounds.maxDistancePoints)
        XCTAssertEqual(clamped.diagonalToleranceDegrees, SwipeDeadzoneBounds.minDiagonalToleranceDegrees)
        XCTAssertEqual(clamped.effectiveThreshold(), 80.0, accuracy: 0.0001)

        XCTAssertFalse(clamped.isAcceptedSwipe(deltaX: .nan, deltaY: 100))
        XCTAssertFalse(clamped.isAcceptedSwipe(deltaX: 100, deltaY: .infinity))
        XCTAssertFalse(clamped.isAcceptedSwipe(deltaX: 50, deltaY: 0))
        XCTAssertTrue(clamped.isAcceptedSwipe(deltaX: 90, deltaY: 2))
        XCTAssertFalse(clamped.isAcceptedSwipe(deltaX: 90, deltaY: 30))

        let disabled = SwipeDeadzonePreferencesSnapshot(isEnabled: false, distancePoints: 40)
        XCTAssertEqual(disabled.effectiveThreshold(), 0)
        XCTAssertFalse(disabled.isAcceptedSwipe(deltaX: 0, deltaY: 0))
        XCTAssertTrue(disabled.isAcceptedSwipe(deltaX: 2, deltaY: 2))
    }

    func testCodableRoundTripAndValidationErrors() throws {
        let snapshot = SwipeDeadzonePreferencesSnapshot(
            isEnabled: true,
            profile: .responsive,
            distancePoints: 32,
            diagonalToleranceDegrees: 25,
            ignoreEdgeStarts: false
        )
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(SwipeDeadzonePreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, snapshot)

        let invalidDistance = """
        {"isEnabled":true,"profile":"balanced","distancePoints":2,"diagonalToleranceDegrees":20,"ignoreEdgeStarts":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(SwipeDeadzonePreferencesSnapshot.self, from: invalidDistance))

        let invalidAngle = """
        {"isEnabled":true,"profile":"balanced","distancePoints":24,"diagonalToleranceDegrees":60,"ignoreEdgeStarts":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(SwipeDeadzonePreferencesSnapshot.self, from: invalidAngle))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "SwipeDeadzonePreferencesTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsSwipeDeadzonePreferencesStore(userDefaults: defaults, storageKey: "test.deadzone")
        XCTAssertEqual(store.load(), .success(nil))

        let custom = SwipeDeadzonePreferencesSnapshot(
            isEnabled: true,
            profile: .strict,
            distancePoints: 40,
            diagonalToleranceDegrees: 15,
            ignoreEdgeStarts: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(store.load(), .success(custom))

        defaults.set(Data("corrupt".utf8), forKey: "test.deadzone")
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testControllerNoOpRecoveryAndReset() {
        let store = InMemorySwipeDeadzonePreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = SwipeDeadzonePreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setProfile(.balanced))
        XCTAssertEqual(store.saveCount, 0)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setProfile(.strict))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.profile, .balanced)

        XCTAssertTrue(controller.setDistancePoints(48))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.distancePoints, 48)
        XCTAssertEqual(store.saveCount, 1)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
