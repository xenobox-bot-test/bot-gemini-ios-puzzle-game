import XCTest
@testable import PuzzleGameCore

final class TileLabelScalePreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryTileLabelScalePreferencesStore()
        let controller = TileLabelScalePreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.scalePercent, 100)
        XCTAssertEqual(controller.snapshot.weight, .semibold)
        XCTAssertTrue(controller.snapshot.useTabularDigits)
        XCTAssertTrue(controller.snapshot.autoShrinkLongNumbers)
        XCTAssertEqual(controller.snapshot.compactStartDigitCount, 4)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setScalePercent(100))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setScalePercent(200))
        XCTAssertEqual(controller.snapshot.scalePercent, TileLabelScaleBounds.maxScalePercent)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setScalePercent(20))
        XCTAssertEqual(controller.snapshot.scalePercent, TileLabelScaleBounds.minScalePercent)

        XCTAssertTrue(controller.setCompactStartDigitCount(10))
        XCTAssertEqual(controller.snapshot.compactStartDigitCount, TileLabelScaleBounds.maxCompactDigitCount)

        XCTAssertTrue(controller.setCompactStartDigitCount(1))
        XCTAssertEqual(controller.snapshot.compactStartDigitCount, TileLabelScaleBounds.minCompactDigitCount)
    }

    func testEffectiveScaleFactorCalculation() {
        let snapshot = TileLabelScalePreferencesSnapshot(
            scalePercent: 100,
            autoShrinkLongNumbers: true,
            compactStartDigitCount: 4
        )
        XCTAssertEqual(snapshot.effectiveScaleFactor(forTileValue: 512), 1.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.effectiveScaleFactor(forTileValue: 1024), 0.9, accuracy: 0.0001)
        XCTAssertEqual(snapshot.effectiveScaleFactor(forTileValue: 16384), 0.8, accuracy: 0.0001)

        let noShrink = TileLabelScalePreferencesSnapshot(
            scalePercent: 120,
            autoShrinkLongNumbers: false
        )
        XCTAssertEqual(noShrink.effectiveScaleFactor(forTileValue: 65536), 1.2, accuracy: 0.0001)
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.tileLabelScalePreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsTileLabelScalePreferencesStore(defaults: defaults)
        let snapshot = TileLabelScalePreferencesSnapshot(
            scalePercent: 115,
            weight: .heavy,
            useTabularDigits: false,
            autoShrinkLongNumbers: true,
            compactStartDigitCount: 5
        )

        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidScale = Data(#"{"scalePercent":200}"#.utf8)
        defaults.set(invalidScale, forKey: UserDefaultsTileLabelScalePreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidDigits = Data(#"{"compactStartDigitCount":9}"#.utf8)
        defaults.set(invalidDigits, forKey: UserDefaultsTileLabelScalePreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemoryTileLabelScalePreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = TileLabelScalePreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setWeight(.heavy))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.weight, .semibold)

        XCTAssertTrue(controller.setUseTabularDigits(false))
        XCTAssertNil(controller.error)
        XCTAssertFalse(controller.snapshot.useTabularDigits)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
