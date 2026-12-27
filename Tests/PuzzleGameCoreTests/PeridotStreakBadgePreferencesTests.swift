import XCTest
@testable import PuzzleGameCore

final class PeridotStreakBadgePreferencesTests: XCTestCase {
    func testDefaultValuesAndClamping() {
        let snapshot = PeridotStreakBadgePreferencesSnapshot.default
        XCTAssertEqual(snapshot.badgeShape, .hexagon)
        XCTAssertEqual(snapshot.badgeScale, 1.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.pulseThreshold, 5.0, accuracy: 0.0001)
        XCTAssertTrue(snapshot.animateOnMilestoneEnabled)

        let clampedLow = PeridotStreakBadgePreferencesSnapshot(
            badgeShape: .circle,
            badgeScale: -0.0,
            pulseThreshold: 0.0,
            animateOnMilestoneEnabled: false
        )
        XCTAssertEqual(clampedLow.badgeScale, 0.75, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.pulseThreshold, 2.0, accuracy: 0.0001)

        let nonFinite = PeridotStreakBadgePreferencesSnapshot(
            badgeShape: .shield,
            badgeScale: .nan,
            pulseThreshold: .infinity,
            animateOnMilestoneEnabled: true
        )
        XCTAssertEqual(nonFinite.badgeScale, 1.0, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.pulseThreshold, 5.0, accuracy: 0.0001)

        let negInfinity = PeridotStreakBadgePreferencesSnapshot(
            badgeShape: .hexagon,
            badgeScale: -.infinity,
            pulseThreshold: -.infinity,
            animateOnMilestoneEnabled: true
        )
        XCTAssertEqual(negInfinity.badgeScale, 1.0, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.pulseThreshold, 5.0, accuracy: 0.0001)
    }

    func testEffectiveScaleAndPulseGuards() {
        let shield = PeridotStreakBadgePreferencesSnapshot(
            badgeShape: .shield,
            badgeScale: 1.0,
            pulseThreshold: 5.0,
            animateOnMilestoneEnabled: true
        )
        XCTAssertEqual(shield.effectiveBadgeScale(streakCount: 0.0), 1.1, accuracy: 0.0001)
        XCTAssertEqual(shield.effectiveBadgeScale(streakCount: 5.0), 1.188, accuracy: 0.0001)
        XCTAssertEqual(shield.effectiveBadgeScale(streakCount: .infinity), 1.188, accuracy: 0.0001)
        XCTAssertEqual(shield.effectiveBadgeScale(streakCount: -.infinity), 1.1, accuracy: 0.0001)
        XCTAssertEqual(shield.effectiveBadgeScale(streakCount: .nan), 1.1, accuracy: 0.0001)
        XCTAssertEqual(shield.effectiveBadgeScale(streakCount: -0.0), 1.1, accuracy: 0.0001)

        XCTAssertTrue(shield.shouldPulse(streakCount: 5.0, isReduceMotionActive: false))
        XCTAssertTrue(shield.shouldPulse(streakCount: .infinity, isReduceMotionActive: false))
        XCTAssertFalse(shield.shouldPulse(streakCount: 5.0, isReduceMotionActive: true))
        XCTAssertFalse(shield.shouldPulse(streakCount: -.infinity, isReduceMotionActive: false))
        XCTAssertFalse(shield.shouldPulse(streakCount: .nan, isReduceMotionActive: false))
        XCTAssertFalse(shield.shouldPulse(streakCount: -0.0, isReduceMotionActive: false))
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = PeridotStreakBadgePreferencesSnapshot(
            badgeShape: .circle,
            badgeScale: 1.25,
            pulseThreshold: 8.0,
            animateOnMilestoneEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(PeridotStreakBadgePreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidScale = Data(#"{"badgeShape":"hexagon","badgeScale":2.5,"pulseThreshold":5.0,"animateOnMilestoneEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(PeridotStreakBadgePreferencesSnapshot.self, from: invalidScale))

        let invalidThreshold = Data(#"{"badgeShape":"hexagon","badgeScale":1.0,"pulseThreshold":25.0,"animateOnMilestoneEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(PeridotStreakBadgePreferencesSnapshot.self, from: invalidThreshold))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "PeridotStreakBadgePreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsPeridotStreakBadgePreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = PeridotStreakBadgePreferencesSnapshot(
            badgeShape: .shield,
            badgeScale: 1.35,
            pulseThreshold: 10.0,
            animateOnMilestoneEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsPeridotStreakBadgePreferencesStore.defaultStorageKey)
        if case .failure(let error) = store.load() {
            XCTAssertEqual(error, .corruptedData)
        } else {
            XCTFail("Expected corruptedData failure.")
        }

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(try? store.load().get(), .default)
    }

    @MainActor
    func testControllerMutationsErrorHandlingAndReset() {
        let store = InMemoryPeridotStreakBadgePreferencesStore()
        let controller = PeridotStreakBadgePreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setBadgeShape(.shield)
        controller.setBadgeScale(1.2)
        controller.setPulseThreshold(9.0)
        controller.setAnimateOnMilestoneEnabled(false)

        XCTAssertEqual(controller.snapshot.badgeShape, .shield)
        XCTAssertEqual(controller.snapshot.badgeScale, 1.2, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.pulseThreshold, 9.0, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.animateOnMilestoneEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setBadgeScale(0.9)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.badgeScale, 1.2, accuracy: 0.0001)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
