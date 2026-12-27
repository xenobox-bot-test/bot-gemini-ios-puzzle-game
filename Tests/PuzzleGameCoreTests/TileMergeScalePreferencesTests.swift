import XCTest
@testable import PuzzleGameCore

final class TileMergeScalePreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryTileMergeScalePreferencesStore()
        let controller = TileMergeScalePreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.style, .bouncy)
        XCTAssertEqual(controller.snapshot.peakScalePercent, 118)
        XCTAssertEqual(controller.snapshot.durationMs, 160)
        XCTAssertTrue(controller.snapshot.dampenInLowPowerMode)
        XCTAssertTrue(controller.snapshot.includeSparklePulse)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setStyle(.bouncy))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setPeakScalePercent(200))
        XCTAssertEqual(controller.snapshot.peakScalePercent, TileMergeScaleBounds.maxPeakScalePercent)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setPeakScalePercent(50))
        XCTAssertEqual(controller.snapshot.peakScalePercent, TileMergeScaleBounds.minPeakScalePercent)

        XCTAssertTrue(controller.setDurationMs(900))
        XCTAssertEqual(controller.snapshot.durationMs, TileMergeScaleBounds.maxDurationMs)

        XCTAssertTrue(controller.setDurationMs(10))
        XCTAssertEqual(controller.snapshot.durationMs, TileMergeScaleBounds.minDurationMs)
    }

    func testEffectivePeakScaleCalculation() {
        let bouncy = TileMergeScalePreferencesSnapshot(style: .bouncy, peakScalePercent: 120, dampenInLowPowerMode: true)
        XCTAssertEqual(bouncy.effectivePeakScale(baseScale: 1.0, isLowPowerMode: false), 1.2, accuracy: 0.0001)
        XCTAssertEqual(bouncy.effectivePeakScale(baseScale: 1.0, isLowPowerMode: true), 1.1, accuracy: 0.0001)
        XCTAssertEqual(bouncy.effectivePeakScale(baseScale: .nan, isLowPowerMode: false), 1.0, accuracy: 0.0001)
        XCTAssertEqual(bouncy.effectivePeakScale(baseScale: .infinity, isLowPowerMode: false), 1.0, accuracy: 0.0001)
        XCTAssertEqual(bouncy.effectivePeakScale(baseScale: .greatestFiniteMagnitude, isLowPowerMode: false), .greatestFiniteMagnitude)

        let subtle = TileMergeScalePreferencesSnapshot(style: .subtle, peakScalePercent: 120, dampenInLowPowerMode: false)
        XCTAssertEqual(subtle.effectivePeakScale(baseScale: 1.0, isLowPowerMode: true), 1.14, accuracy: 0.0001)
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.tileMergeScalePreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsTileMergeScalePreferencesStore(defaults: defaults)
        let snapshot = TileMergeScalePreferencesSnapshot(
            style: .snappy,
            peakScalePercent: 125,
            durationMs: 120,
            dampenInLowPowerMode: false,
            includeSparklePulse: false
        )

        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidPeak = Data(#"{"peakScalePercent":99}"#.utf8)
        defaults.set(invalidPeak, forKey: UserDefaultsTileMergeScalePreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidDuration = Data(#"{"durationMs":500}"#.utf8)
        defaults.set(invalidDuration, forKey: UserDefaultsTileMergeScalePreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemoryTileMergeScalePreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = TileMergeScalePreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setStyle(.snappy))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.style, .bouncy)

        XCTAssertTrue(controller.setIncludeSparklePulse(false))
        XCTAssertNil(controller.error)
        XCTAssertFalse(controller.snapshot.includeSparklePulse)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
