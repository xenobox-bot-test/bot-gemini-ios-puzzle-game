import Foundation
import XCTest
@testable import PuzzleGameCore

final class GestureHapticPatternCatalogTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.gesture.haptic.pattern.catalog.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testSelectionIntensityAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.gesture_haptic_pattern_catalog.v1"
        let store = UserDefaultsGestureHapticPatternCatalogStore(userDefaults: defaults, key: key)
        let controller = GestureHapticPatternCatalogController(store: store)

        XCTAssertTrue(controller.snapshot.isEnabled)
        XCTAssertEqual(controller.snapshot.activeEventCount, 5)
        XCTAssertEqual(controller.snapshot.summaryLabel, "5/5 active · 80%")

        XCTAssertTrue(controller.setIntensityScale(0.5))
        XCTAssertTrue(controller.setPattern(.off, for: .tileMove))
        XCTAssertTrue(controller.setPattern(.strongImpact, for: .comboChain))
        XCTAssertEqual(controller.snapshot.activeEventCount, 4)
        XCTAssertEqual(controller.snapshot.effectiveIntensity(for: .tileMove), 0.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.effectiveIntensity(for: .comboChain), 0.5, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.summaryLabel, "4/5 active · 50%")
        XCTAssertNil(controller.lastError)

        let reloaded = GestureHapticPatternCatalogController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        XCTAssertNil(reloaded.lastError)

        XCTAssertTrue(reloaded.setEnabled(false))
        XCTAssertEqual(reloaded.snapshot.activeEventCount, 0)
        XCTAssertEqual(reloaded.snapshot.effectiveIntensity(for: .comboChain), 0.0, accuracy: 0.0001)
        XCTAssertEqual(reloaded.snapshot.summaryLabel, "Haptics off")

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, GestureHapticPatternCatalogSnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationAndApplyAll() {
        let store = CountingGestureHapticPatternCatalogStore()
        let controller = GestureHapticPatternCatalogController(store: store)

        XCTAssertFalse(controller.setIntensityScale(-0.1))
        XCTAssertEqual(controller.lastError, .invalidIntensityScale)
        XCTAssertFalse(controller.setIntensityScale(1.2))
        XCTAssertEqual(controller.lastError, .invalidIntensityScale)
        XCTAssertFalse(controller.setIntensityScale(.nan))
        XCTAssertEqual(controller.lastError, .invalidIntensityScale)
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.applyPatternToAll(.crispPulse))
        XCTAssertEqual(store.saveCallCount, 1)
        for event in GestureHapticEventKind.allCases {
            XCTAssertEqual(controller.snapshot.pattern(for: event), .crispPulse)
        }
        XCTAssertTrue(controller.applyPatternToAll(.crispPulse))
        XCTAssertEqual(store.saveCallCount, 1)
    }

    func testNoOpSaveGuardAndSaveFailureHandling() {
        let store = CountingGestureHapticPatternCatalogStore()
        let controller = GestureHapticPatternCatalogController(store: store)

        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertTrue(controller.setIntensityScale(GestureHapticPatternCatalogBounds.defaultIntensityScale))
        XCTAssertTrue(controller.setPattern(.lightTap, for: .tileMove))
        XCTAssertEqual(store.saveCallCount, 0)

        store.shouldFailSave = true
        XCTAssertFalse(controller.setEnabled(false))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertTrue(controller.snapshot.isEnabled)
        XCTAssertFalse(controller.setEnabled(true))
        XCTAssertEqual(controller.lastError, .saveFailed)

        controller.clearError()
        XCTAssertNil(controller.lastError)
    }

    func testCorruptedDataRejectedAndBlocksMutationsUntilReset() {
        let defaults = makeIsolatedDefaults()
        let key = "test.gesture_haptic_pattern_catalog.corrupted.v1"
        let store = UserDefaultsGestureHapticPatternCatalogStore(userDefaults: defaults, key: key)

        defaults.set(Data("invalid-json".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? GestureHapticPatternCatalogError, .corruptedData)
        }

        let invalidScale = GestureHapticPatternCatalogSnapshot(intensityScale: 2.0)
        defaults.set(try! JSONEncoder().encode(invalidScale), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? GestureHapticPatternCatalogError, .corruptedData)
        }

        let unknownEvent = GestureHapticPatternCatalogSnapshot(eventPatterns: ["unknownEvent": .lightTap])
        defaults.set(try! JSONEncoder().encode(unknownEvent), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? GestureHapticPatternCatalogError, .corruptedData)
        }

        let counting = CountingGestureHapticPatternCatalogStore()
        counting.shouldFailLoad = true
        let controller = GestureHapticPatternCatalogController(store: counting)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setEnabled(false))
        XCTAssertFalse(controller.setIntensityScale(0.5))
        XCTAssertFalse(controller.setPattern(.off, for: .tileMove))
        XCTAssertFalse(controller.applyPatternToAll(.off))
        XCTAssertEqual(counting.saveCallCount, 0)

        controller.reset()
        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.setIntensityScale(0.6))
        XCTAssertEqual(counting.saveCallCount, 1)
    }
}

private final class CountingGestureHapticPatternCatalogStore: GestureHapticPatternCatalogStore {
    var snapshot: GestureHapticPatternCatalogSnapshot?
    var saveCallCount = 0
    var shouldFailLoad = false
    var shouldFailSave = false

    func load() throws -> GestureHapticPatternCatalogSnapshot? {
        if shouldFailLoad {
            throw GestureHapticPatternCatalogError.corruptedData
        }
        return snapshot
    }

    func save(_ snapshot: GestureHapticPatternCatalogSnapshot) throws {
        saveCallCount += 1
        if shouldFailSave {
            throw GestureHapticPatternCatalogError.saveFailed
        }
        self.snapshot = snapshot
    }

    func clear() {
        snapshot = nil
        shouldFailLoad = false
    }
}
