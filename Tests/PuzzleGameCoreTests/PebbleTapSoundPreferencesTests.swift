import XCTest
@testable import PuzzleGameCore

final class PebbleTapSoundPreferencesTests: XCTestCase {
    func testSnapshotClampsOutOfRangeValues() {
        let low = PebbleTapSoundPreferencesSnapshot(
            isEnabled: true,
            material: .riverStone,
            volumePercent: 0,
            pitchVariancePercent: -5,
            muteDuringSilentMode: true
        )
        XCTAssertEqual(low.volumePercent, PebbleTapSoundBounds.minVolumePercent)
        XCTAssertEqual(low.pitchVariancePercent, PebbleTapSoundBounds.minPitchVariancePercent)

        let high = PebbleTapSoundPreferencesSnapshot(
            isEnabled: true,
            material: .bamboo,
            volumePercent: 500,
            pitchVariancePercent: 99,
            muteDuringSilentMode: false
        )
        XCTAssertEqual(high.volumePercent, PebbleTapSoundBounds.maxVolumePercent)
        XCTAssertEqual(high.pitchVariancePercent, PebbleTapSoundBounds.maxPitchVariancePercent)
    }

    func testGainSilentModeAndPitchMultiplierGuards() {
        let snapshot = PebbleTapSoundPreferencesSnapshot(
            isEnabled: true,
            material: .bamboo,
            volumePercent: 50,
            pitchVariancePercent: 10,
            muteDuringSilentMode: true
        )
        XCTAssertEqual(snapshot.effectiveGain(isSilentModeActive: true), 0)
        XCTAssertEqual(snapshot.effectiveGain(isSilentModeActive: false), 0.475, accuracy: 1e-9)
        XCTAssertEqual(snapshot.pitchMultiplier(seedNormalized: 0), 1.0, accuracy: 1e-9)
        XCTAssertEqual(snapshot.pitchMultiplier(seedNormalized: 2.0), 1.1, accuracy: 1e-9)
        XCTAssertEqual(snapshot.pitchMultiplier(seedNormalized: -2.0), 0.9, accuracy: 1e-9)
        XCTAssertEqual(snapshot.pitchMultiplier(seedNormalized: .nan), 1.0)
        XCTAssertEqual(snapshot.pitchMultiplier(seedNormalized: .infinity), 1.0)
    }

    func testCodableRoundTripAndInvalidRangeRejection() throws {
        let original = PebbleTapSoundPreferencesSnapshot(
            isEnabled: true,
            material: .ceramic,
            volumePercent: 75,
            pitchVariancePercent: 12,
            muteDuringSilentMode: false
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(PebbleTapSoundPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalid = #"{"isEnabled":true,"material":"bamboo","volumePercent":1,"pitchVariancePercent":8,"muteDuringSilentMode":true}"#.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(PebbleTapSoundPreferencesSnapshot.self, from: invalid))
    }

    func testUserDefaultsStorePersistenceAndCorruptionHandling() throws {
        let suiteName = "PebbleTapSoundPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsPebbleTapSoundPreferencesStore(userDefaults: defaults)
        XCTAssertNil(try store.load().get())

        let snapshot = PebbleTapSoundPreferencesSnapshot(
            isEnabled: true,
            material: .ceramic,
            volumePercent: 45,
            pitchVariancePercent: 5,
            muteDuringSilentMode: true
        )
        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(try store.load().get(), snapshot)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsPebbleTapSoundPreferencesStore.defaultStorageKey)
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
        let store = InMemoryPebbleTapSoundPreferencesStore()
        let controller = PebbleTapSoundPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setMaterial(.ceramic))
        XCTAssertEqual(controller.snapshot.material, .ceramic)
        XCTAssertEqual(store.saveCount, 1)

        XCTAssertTrue(controller.setMaterial(.ceramic))
        XCTAssertEqual(store.saveCount, 1)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setVolumePercent(85))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.volumePercent, PebbleTapSoundBounds.defaultVolumePercent)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(store.clearCount, 1)
    }
}
