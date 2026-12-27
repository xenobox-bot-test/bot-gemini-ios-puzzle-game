import XCTest
@testable import PuzzleGameCore

final class SwipeDeadZonePreferencesTests: XCTestCase {
    func testSnapshotClampsOutOfRangeValues() {
        let low = SwipeDeadZonePreferencesSnapshot(
            isEnabled: true,
            profile: .responsive,
            thresholdPoints: 1,
            dominanceRatioPercent: 50,
            ignoreDiagonalFlicks: true
        )
        XCTAssertEqual(low.thresholdPoints, SwipeDeadZoneBounds.minThresholdPoints)
        XCTAssertEqual(low.dominanceRatioPercent, SwipeDeadZoneBounds.minDominanceRatioPercent)

        let high = SwipeDeadZonePreferencesSnapshot(
            isEnabled: true,
            profile: .steady,
            thresholdPoints: 500,
            dominanceRatioPercent: 900,
            ignoreDiagonalFlicks: false
        )
        XCTAssertEqual(high.thresholdPoints, SwipeDeadZoneBounds.maxThresholdPoints)
        XCTAssertEqual(high.dominanceRatioPercent, SwipeDeadZoneBounds.maxDominanceRatioPercent)
    }

    func testResolveDirectionFiltersShortAndDiagonalSwipes() {
        let snapshot = SwipeDeadZonePreferencesSnapshot(
            isEnabled: true,
            profile: .balanced,
            thresholdPoints: 24,
            dominanceRatioPercent: 150,
            ignoreDiagonalFlicks: true
        )

        XCTAssertNil(snapshot.resolveDirection(deltaX: 10, deltaY: 5))
        XCTAssertEqual(snapshot.resolveDirection(deltaX: 30, deltaY: 10), .right)
        XCTAssertEqual(snapshot.resolveDirection(deltaX: -30, deltaY: 10), .left)
        XCTAssertEqual(snapshot.resolveDirection(deltaX: 10, deltaY: 30), .down)
        XCTAssertEqual(snapshot.resolveDirection(deltaX: 10, deltaY: -30), .up)
        XCTAssertNil(snapshot.resolveDirection(deltaX: 30, deltaY: 25))
    }

    func testResolveDirectionDisabledUsesMinimumThresholdAndGuardsNonFinite() {
        let snapshot = SwipeDeadZonePreferencesSnapshot(
            isEnabled: false,
            profile: .steady,
            thresholdPoints: 50,
            dominanceRatioPercent: 200,
            ignoreDiagonalFlicks: true
        )

        XCTAssertEqual(snapshot.effectiveThresholdPoints(), Double(SwipeDeadZoneBounds.minThresholdPoints))
        XCTAssertEqual(snapshot.resolveDirection(deltaX: 14, deltaY: 12), .right)
        XCTAssertNil(snapshot.resolveDirection(deltaX: 14, deltaY: 14))
        XCTAssertNil(snapshot.resolveDirection(deltaX: .nan, deltaY: 30))
        XCTAssertNil(snapshot.resolveDirection(deltaX: .infinity, deltaY: 0))
        XCTAssertNil(snapshot.resolveDirection(deltaX: -.greatestFiniteMagnitude, deltaY: .infinity))
        XCTAssertEqual(snapshot.resolveDirection(deltaX: .greatestFiniteMagnitude, deltaY: .greatestFiniteMagnitude * 0.5), .right)
    }

    func testCodableRoundTripAndInvalidRangeRejection() throws {
        let original = SwipeDeadZonePreferencesSnapshot(
            isEnabled: true,
            profile: .steady,
            thresholdPoints: 36,
            dominanceRatioPercent: 160,
            ignoreDiagonalFlicks: true
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SwipeDeadZonePreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidThreshold = #"{"isEnabled":true,"profile":"balanced","thresholdPoints":5,"dominanceRatioPercent":135,"ignoreDiagonalFlicks":true}"#.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(SwipeDeadZonePreferencesSnapshot.self, from: invalidThreshold))

        let invalidRatio = #"{"isEnabled":true,"profile":"balanced","thresholdPoints":24,"dominanceRatioPercent":250,"ignoreDiagonalFlicks":true}"#.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(SwipeDeadZonePreferencesSnapshot.self, from: invalidRatio))
    }

    func testUserDefaultsStorePersistenceAndCorruptionHandling() throws {
        let suiteName = "SwipeDeadZonePreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsSwipeDeadZonePreferencesStore(userDefaults: defaults)
        XCTAssertNil(try store.load().get())

        let snapshot = SwipeDeadZonePreferencesSnapshot(
            isEnabled: true,
            profile: .responsive,
            thresholdPoints: 16,
            dominanceRatioPercent: 120,
            ignoreDiagonalFlicks: false
        )
        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(try store.load().get(), snapshot)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsSwipeDeadZonePreferencesStore.defaultStorageKey)
        if case .failure(let error) = store.load() {
            XCTAssertEqual(error, .corruptedData)
        } else {
            XCTFail("Expected corruptedData error")
        }

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertNil(try store.load().get())
    }

    @MainActor
    func testControllerMutationsErrorsAndReset() {
        let store = InMemorySwipeDeadZonePreferencesStore()
        let controller = SwipeDeadZonePreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setProfile(.steady))
        XCTAssertEqual(controller.snapshot.thresholdPoints, SwipeDeadZoneProfile.steady.recommendedThresholdPoints)
        XCTAssertEqual(controller.snapshot.dominanceRatioPercent, SwipeDeadZoneProfile.steady.recommendedDominanceRatioPercent)
        XCTAssertEqual(store.saveCount, 1)

        XCTAssertTrue(controller.setProfile(.steady))
        XCTAssertEqual(store.saveCount, 1)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setThresholdPoints(42))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.thresholdPoints, SwipeDeadZoneProfile.steady.recommendedThresholdPoints)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(store.clearCount, 1)
    }
}
