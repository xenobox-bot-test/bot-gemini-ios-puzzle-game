import XCTest
@testable import PuzzleGameCore

final class BoardShakeReductionPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryBoardShakeReductionPreferencesStore()
        let controller = BoardShakeReductionPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.level, .reduced)
        XCTAssertEqual(controller.snapshot.amplitudePercent, 50)
        XCTAssertEqual(controller.snapshot.maxEventsPerSecond, 3)
        XCTAssertTrue(controller.snapshot.disableOnLowPowerMode)
        XCTAssertTrue(controller.snapshot.replaceWithBorderFlash)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setLevel(.reduced))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setAmplitudePercent(200))
        XCTAssertEqual(controller.snapshot.amplitudePercent, BoardShakeReductionBounds.maxAmplitudePercent)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setAmplitudePercent(-20))
        XCTAssertEqual(controller.snapshot.amplitudePercent, BoardShakeReductionBounds.minAmplitudePercent)

        XCTAssertTrue(controller.setMaxEventsPerSecond(20))
        XCTAssertEqual(controller.snapshot.maxEventsPerSecond, BoardShakeReductionBounds.maxMaxEventsPerSecond)

        XCTAssertTrue(controller.setMaxEventsPerSecond(0))
        XCTAssertEqual(controller.snapshot.maxEventsPerSecond, BoardShakeReductionBounds.minMaxEventsPerSecond)
    }

    func testEffectiveAmplitudeCalculation() {
        let off = BoardShakeReductionPreferencesSnapshot(level: .off, amplitudePercent: 100)
        XCTAssertEqual(off.effectiveAmplitude(basePoints: 8.0, isLowPowerMode: false), 0.0, accuracy: 0.0001)

        let reduced = BoardShakeReductionPreferencesSnapshot(
            level: .reduced,
            amplitudePercent: 80,
            disableOnLowPowerMode: true
        )
        XCTAssertEqual(reduced.effectiveAmplitude(basePoints: 10.0, isLowPowerMode: false), 4.0, accuracy: 0.0001)
        XCTAssertEqual(reduced.effectiveAmplitude(basePoints: 10.0, isLowPowerMode: true), 0.0, accuracy: 0.0001)

        let full = BoardShakeReductionPreferencesSnapshot(
            level: .full,
            amplitudePercent: 100,
            disableOnLowPowerMode: false
        )
        XCTAssertEqual(full.effectiveAmplitude(basePoints: 10.0, isLowPowerMode: true), 10.0, accuracy: 0.0001)
        XCTAssertEqual(full.effectiveAmplitude(basePoints: .nan, isLowPowerMode: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(full.effectiveAmplitude(basePoints: .infinity, isLowPowerMode: false), 0.0, accuracy: 0.0001)
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.boardShakeReductionPreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsBoardShakeReductionPreferencesStore(defaults: defaults)
        let snapshot = BoardShakeReductionPreferencesSnapshot(
            level: .full,
            amplitudePercent: 70,
            maxEventsPerSecond: 4,
            disableOnLowPowerMode: false,
            replaceWithBorderFlash: false
        )

        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidAmplitude = Data(#"{"amplitudePercent":150}"#.utf8)
        defaults.set(invalidAmplitude, forKey: UserDefaultsBoardShakeReductionPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidMaxEvents = Data(#"{"maxEventsPerSecond":10}"#.utf8)
        defaults.set(invalidMaxEvents, forKey: UserDefaultsBoardShakeReductionPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemoryBoardShakeReductionPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = BoardShakeReductionPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setLevel(.off))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.level, .reduced)

        XCTAssertTrue(controller.setReplaceWithBorderFlash(false))
        XCTAssertNil(controller.error)
        XCTAssertFalse(controller.snapshot.replaceWithBorderFlash)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
