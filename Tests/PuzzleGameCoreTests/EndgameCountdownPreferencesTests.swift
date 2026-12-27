import XCTest
@testable import PuzzleGameCore

final class EndgameCountdownPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryEndgameCountdownPreferencesStore()
        let controller = EndgameCountdownPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.style, .pulse)
        XCTAssertEqual(controller.snapshot.triggerEmptyCells, 2)
        XCTAssertEqual(controller.snapshot.pulseIntervalMs, 750)
        XCTAssertFalse(controller.snapshot.dimSurroundingTiles)
        XCTAssertTrue(controller.snapshot.playTensionHaptic)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setStyle(.pulse))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setTriggerEmptyCells(10))
        XCTAssertEqual(controller.snapshot.triggerEmptyCells, EndgameCountdownBounds.maxTriggerEmptyCells)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setTriggerEmptyCells(0))
        XCTAssertEqual(controller.snapshot.triggerEmptyCells, EndgameCountdownBounds.minTriggerEmptyCells)

        XCTAssertTrue(controller.setPulseIntervalMs(5000))
        XCTAssertEqual(controller.snapshot.pulseIntervalMs, EndgameCountdownBounds.maxPulseIntervalMs)

        XCTAssertTrue(controller.setPulseIntervalMs(50))
        XCTAssertEqual(controller.snapshot.pulseIntervalMs, EndgameCountdownBounds.minPulseIntervalMs)
    }

    func testIsActiveMatrix() {
        let off = EndgameCountdownPreferencesSnapshot(style: .off, triggerEmptyCells: 3)
        XCTAssertFalse(off.isActive(emptyCellCount: 1))

        let pulse = EndgameCountdownPreferencesSnapshot(style: .pulse, triggerEmptyCells: 2)
        XCTAssertFalse(pulse.isActive(emptyCellCount: -1))
        XCTAssertTrue(pulse.isActive(emptyCellCount: 0))
        XCTAssertTrue(pulse.isActive(emptyCellCount: 2))
        XCTAssertFalse(pulse.isActive(emptyCellCount: 3))
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.endgameCountdownPreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsEndgameCountdownPreferencesStore(defaults: defaults)
        let snapshot = EndgameCountdownPreferencesSnapshot(
            style: .dramatic,
            triggerEmptyCells: 3,
            pulseIntervalMs: 500,
            dimSurroundingTiles: true,
            playTensionHaptic: false
        )

        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidCells = Data(#"{"triggerEmptyCells":8}"#.utf8)
        defaults.set(invalidCells, forKey: UserDefaultsEndgameCountdownPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidInterval = Data(#"{"pulseIntervalMs":100}"#.utf8)
        defaults.set(invalidInterval, forKey: UserDefaultsEndgameCountdownPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemoryEndgameCountdownPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = EndgameCountdownPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setStyle(.dramatic))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.style, .pulse)

        XCTAssertTrue(controller.setDimSurroundingTiles(true))
        XCTAssertNil(controller.error)
        XCTAssertTrue(controller.snapshot.dimSurroundingTiles)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
