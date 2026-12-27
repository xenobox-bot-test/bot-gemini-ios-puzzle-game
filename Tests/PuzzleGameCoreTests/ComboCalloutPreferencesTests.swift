import XCTest
@testable import PuzzleGameCore

final class ComboCalloutPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryComboCalloutPreferencesStore()
        let controller = ComboCalloutPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.style, .compact)
        XCTAssertEqual(controller.snapshot.minComboToShow, 3)
        XCTAssertEqual(controller.snapshot.durationMs, 900)
        XCTAssertEqual(controller.snapshot.scaleBoostPercent, 115)
        XCTAssertTrue(controller.snapshot.showMultiplierTag)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setStyle(.compact))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setMinComboToShow(99))
        XCTAssertEqual(controller.snapshot.minComboToShow, ComboCalloutBounds.maxComboToShow)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setMinComboToShow(0))
        XCTAssertEqual(controller.snapshot.minComboToShow, ComboCalloutBounds.minComboToShow)

        XCTAssertTrue(controller.setDurationMs(9999))
        XCTAssertEqual(controller.snapshot.durationMs, ComboCalloutBounds.maxDurationMs)

        XCTAssertTrue(controller.setScaleBoostPercent(200))
        XCTAssertEqual(controller.snapshot.scaleBoostPercent, ComboCalloutBounds.maxScaleBoostPercent)
    }

    func testCalloutMatrixAndScaleFactor() {
        let off = ComboCalloutPreferencesSnapshot(style: .off, minComboToShow: 2, scaleBoostPercent: 120)
        XCTAssertFalse(off.shouldShowCallout(comboCount: 5))
        XCTAssertEqual(off.effectiveScaleFactor(baseScale: 1.0), 1.0, accuracy: 0.0001)

        let expressive = ComboCalloutPreferencesSnapshot(style: .expressive, minComboToShow: 3, scaleBoostPercent: 120)
        XCTAssertFalse(expressive.shouldShowCallout(comboCount: 2))
        XCTAssertTrue(expressive.shouldShowCallout(comboCount: 3))
        XCTAssertEqual(expressive.effectiveScaleFactor(baseScale: 1.0), 1.2, accuracy: 0.0001)
        XCTAssertEqual(expressive.effectiveScaleFactor(baseScale: .nan), 1.0, accuracy: 0.0001)
        XCTAssertEqual(expressive.effectiveScaleFactor(baseScale: .infinity), 1.0, accuracy: 0.0001)
        XCTAssertEqual(expressive.effectiveScaleFactor(baseScale: .greatestFiniteMagnitude), .greatestFiniteMagnitude)
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.comboCalloutPreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsComboCalloutPreferencesStore(defaults: defaults)
        let snapshot = ComboCalloutPreferencesSnapshot(
            style: .expressive,
            minComboToShow: 4,
            durationMs: 1200,
            scaleBoostPercent: 125,
            showMultiplierTag: false
        )

        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidCombo = Data(#"{"minComboToShow":1}"#.utf8)
        defaults.set(invalidCombo, forKey: UserDefaultsComboCalloutPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidBoost = Data(#"{"scaleBoostPercent":180}"#.utf8)
        defaults.set(invalidBoost, forKey: UserDefaultsComboCalloutPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemoryComboCalloutPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = ComboCalloutPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setStyle(.expressive))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.style, .compact)

        XCTAssertTrue(controller.setShowMultiplierTag(false))
        XCTAssertNil(controller.error)
        XCTAssertFalse(controller.snapshot.showMultiplierTag)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
