import XCTest
@testable import PuzzleGameCore

final class KimberliteVictoryConfettiPreferencesTests: XCTestCase {
    func testDefaultValuesAndClamping() {
        let snapshot = KimberliteVictoryConfettiPreferencesSnapshot.default
        XCTAssertEqual(snapshot.burstPattern, .fountain)
        XCTAssertEqual(snapshot.particleCount, 80.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.durationSeconds, 2.2, accuracy: 0.0001)
        XCTAssertTrue(snapshot.respectReduceMotionEnabled)

        let clampedLow = KimberliteVictoryConfettiPreferencesSnapshot(
            burstPattern: .rain,
            particleCount: -0.0,
            durationSeconds: 0.0,
            respectReduceMotionEnabled: false
        )
        XCTAssertEqual(clampedLow.particleCount, 20.0, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.durationSeconds, 0.5, accuracy: 0.0001)

        let nonFinite = KimberliteVictoryConfettiPreferencesSnapshot(
            burstPattern: .radial,
            particleCount: .nan,
            durationSeconds: .infinity,
            respectReduceMotionEnabled: true
        )
        XCTAssertEqual(nonFinite.particleCount, 80.0, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.durationSeconds, 2.2, accuracy: 0.0001)

        let negInfinity = KimberliteVictoryConfettiPreferencesSnapshot(
            burstPattern: .fountain,
            particleCount: -.infinity,
            durationSeconds: -.infinity,
            respectReduceMotionEnabled: true
        )
        XCTAssertEqual(negInfinity.particleCount, 80.0, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.durationSeconds, 2.2, accuracy: 0.0001)
    }

    func testEffectiveParticleCountAndDurationGuards() {
        let radial = KimberliteVictoryConfettiPreferencesSnapshot(
            burstPattern: .radial,
            particleCount: 100.0,
            durationSeconds: 2.0,
            respectReduceMotionEnabled: true
        )
        XCTAssertEqual(radial.effectiveParticleCount(isReduceMotionActive: false), 120.0, accuracy: 0.0001)
        XCTAssertEqual(radial.effectiveParticleCount(isReduceMotionActive: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(radial.effectiveParticleCount(isReduceMotionActive: true).sign, .plus)

        XCTAssertEqual(radial.effectiveDurationSeconds(streakCount: 0.0), 2.0, accuracy: 0.0001)
        XCTAssertEqual(radial.effectiveDurationSeconds(streakCount: 10.0), 3.0, accuracy: 0.0001)
        XCTAssertEqual(radial.effectiveDurationSeconds(streakCount: .infinity), 3.0, accuracy: 0.0001)
        XCTAssertEqual(radial.effectiveDurationSeconds(streakCount: -.infinity), 2.0, accuracy: 0.0001)
        XCTAssertEqual(radial.effectiveDurationSeconds(streakCount: .nan), 2.0, accuracy: 0.0001)
        XCTAssertEqual(radial.effectiveDurationSeconds(streakCount: -0.0), 2.0, accuracy: 0.0001)
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = KimberliteVictoryConfettiPreferencesSnapshot(
            burstPattern: .rain,
            particleCount: 120.0,
            durationSeconds: 3.5,
            respectReduceMotionEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(KimberliteVictoryConfettiPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidCount = Data(#"{"burstPattern":"fountain","particleCount":300.0,"durationSeconds":2.2,"respectReduceMotionEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(KimberliteVictoryConfettiPreferencesSnapshot.self, from: invalidCount))

        let invalidDuration = Data(#"{"burstPattern":"fountain","particleCount":80.0,"durationSeconds":9.0,"respectReduceMotionEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(KimberliteVictoryConfettiPreferencesSnapshot.self, from: invalidDuration))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "KimberliteVictoryConfettiPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsKimberliteVictoryConfettiPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = KimberliteVictoryConfettiPreferencesSnapshot(
            burstPattern: .radial,
            particleCount: 150.0,
            durationSeconds: 4.0,
            respectReduceMotionEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsKimberliteVictoryConfettiPreferencesStore.defaultStorageKey)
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
        let store = InMemoryKimberliteVictoryConfettiPreferencesStore()
        let controller = KimberliteVictoryConfettiPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setBurstPattern(.radial)
        controller.setParticleCount(140.0)
        controller.setDurationSeconds(3.2)
        controller.setRespectReduceMotionEnabled(false)

        XCTAssertEqual(controller.snapshot.burstPattern, .radial)
        XCTAssertEqual(controller.snapshot.particleCount, 140.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.durationSeconds, 3.2, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.respectReduceMotionEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setParticleCount(60.0)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.particleCount, 140.0, accuracy: 0.0001)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
