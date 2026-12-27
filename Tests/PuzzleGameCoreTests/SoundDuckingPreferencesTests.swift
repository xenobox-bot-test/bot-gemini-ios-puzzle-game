import XCTest
@testable import PuzzleGameCore

final class SoundDuckingPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemorySoundDuckingPreferencesStore()
        let controller = SoundDuckingPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.strength, .subtle)
        XCTAssertEqual(controller.snapshot.duckPercent, 40)
        XCTAssertEqual(controller.snapshot.restoreDelayMs, 350)
        XCTAssertTrue(controller.snapshot.duckDuringMilestone)
        XCTAssertTrue(controller.snapshot.respectSilentSwitch)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setStrength(.subtle))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setDuckPercent(120))
        XCTAssertEqual(controller.snapshot.duckPercent, SoundDuckingBounds.maxDuckPercent)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setDuckPercent(0))
        XCTAssertEqual(controller.snapshot.duckPercent, SoundDuckingBounds.minDuckPercent)

        XCTAssertTrue(controller.setRestoreDelayMs(5000))
        XCTAssertEqual(controller.snapshot.restoreDelayMs, SoundDuckingBounds.maxRestoreDelayMs)

        XCTAssertTrue(controller.setRestoreDelayMs(10))
        XCTAssertEqual(controller.snapshot.restoreDelayMs, SoundDuckingBounds.minRestoreDelayMs)
    }

    func testEffectiveBackgroundVolumeCalculation() {
        let off = SoundDuckingPreferencesSnapshot(strength: .off, duckPercent: 50)
        XCTAssertEqual(off.effectiveBackgroundVolume(baseVolume: 0.8), 0.8, accuracy: 0.0001)

        let subtle = SoundDuckingPreferencesSnapshot(strength: .subtle, duckPercent: 50)
        XCTAssertEqual(subtle.effectiveBackgroundVolume(baseVolume: 1.0), 0.7, accuracy: 0.0001)

        let strong = SoundDuckingPreferencesSnapshot(strength: .strong, duckPercent: 50)
        XCTAssertEqual(strong.effectiveBackgroundVolume(baseVolume: 1.0), 0.5, accuracy: 0.0001)
        XCTAssertEqual(strong.effectiveBackgroundVolume(baseVolume: 2.0), 0.5, accuracy: 0.0001)
        XCTAssertEqual(strong.effectiveBackgroundVolume(baseVolume: -0.5), 0.0, accuracy: 0.0001)
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.soundDuckingPreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsSoundDuckingPreferencesStore(defaults: defaults)
        let snapshot = SoundDuckingPreferencesSnapshot(
            strength: .strong,
            duckPercent: 60,
            restoreDelayMs: 500,
            duckDuringMilestone: false,
            respectSilentSwitch: false
        )

        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidDuck = Data(#"{"duckPercent":95}"#.utf8)
        defaults.set(invalidDuck, forKey: UserDefaultsSoundDuckingPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidDelay = Data(#"{"restoreDelayMs":50}"#.utf8)
        defaults.set(invalidDelay, forKey: UserDefaultsSoundDuckingPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemorySoundDuckingPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = SoundDuckingPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setStrength(.strong))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.strength, .subtle)

        XCTAssertTrue(controller.setRespectSilentSwitch(false))
        XCTAssertNil(controller.error)
        XCTAssertFalse(controller.snapshot.respectSilentSwitch)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
