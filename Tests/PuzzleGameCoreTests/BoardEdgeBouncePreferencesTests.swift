import XCTest
@testable import PuzzleGameCore

final class BoardEdgeBouncePreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryBoardEdgeBouncePreferencesStore()
        let controller = BoardEdgeBouncePreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.style, .subtle)
        XCTAssertEqual(controller.snapshot.intensityPercent, 60)
        XCTAssertEqual(controller.snapshot.durationMs, 140)
        XCTAssertTrue(controller.snapshot.playBumpHaptic)
        XCTAssertTrue(controller.snapshot.flashBlockedBorder)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setStyle(.subtle))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setIntensityPercent(250))
        XCTAssertEqual(controller.snapshot.intensityPercent, BoardEdgeBounceBounds.maxIntensityPercent)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setIntensityPercent(0))
        XCTAssertEqual(controller.snapshot.intensityPercent, BoardEdgeBounceBounds.minIntensityPercent)

        XCTAssertTrue(controller.setDurationMs(999))
        XCTAssertEqual(controller.snapshot.durationMs, BoardEdgeBounceBounds.maxDurationMs)

        XCTAssertTrue(controller.setDurationMs(5))
        XCTAssertEqual(controller.snapshot.durationMs, BoardEdgeBounceBounds.minDurationMs)
    }

    func testDisplacementPointsCalculation() {
        let off = BoardEdgeBouncePreferencesSnapshot(style: .off, intensityPercent: 100)
        XCTAssertEqual(off.displacementPoints(baseOffset: 10.0), 0.0, accuracy: 0.0001)

        let subtle = BoardEdgeBouncePreferencesSnapshot(style: .subtle, intensityPercent: 80)
        XCTAssertEqual(subtle.displacementPoints(baseOffset: 10.0), 6.0, accuracy: 0.0001)

        let snappy = BoardEdgeBouncePreferencesSnapshot(style: .snappy, intensityPercent: 80)
        XCTAssertEqual(snappy.displacementPoints(baseOffset: 10.0), 10.0, accuracy: 0.0001)
        XCTAssertEqual(snappy.displacementPoints(baseOffset: -5.0), 0.0, accuracy: 0.0001)
        XCTAssertEqual(snappy.displacementPoints(baseOffset: .nan), 0.0, accuracy: 0.0001)
        XCTAssertEqual(snappy.displacementPoints(baseOffset: .infinity), 0.0, accuracy: 0.0001)
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.boardEdgeBouncePreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsBoardEdgeBouncePreferencesStore(defaults: defaults)
        let snapshot = BoardEdgeBouncePreferencesSnapshot(
            style: .snappy,
            intensityPercent: 90,
            durationMs: 200,
            playBumpHaptic: false,
            flashBlockedBorder: true
        )

        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidIntensity = Data(#"{"intensityPercent":150}"#.utf8)
        defaults.set(invalidIntensity, forKey: UserDefaultsBoardEdgeBouncePreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidDuration = Data(#"{"durationMs":20}"#.utf8)
        defaults.set(invalidDuration, forKey: UserDefaultsBoardEdgeBouncePreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemoryBoardEdgeBouncePreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = BoardEdgeBouncePreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setStyle(.snappy))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.style, .subtle)

        XCTAssertTrue(controller.setFlashBlockedBorder(false))
        XCTAssertNil(controller.error)
        XCTAssertFalse(controller.snapshot.flashBlockedBorder)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
