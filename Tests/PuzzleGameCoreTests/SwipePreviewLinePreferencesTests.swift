import XCTest
@testable import PuzzleGameCore

final class SwipePreviewLinePreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemorySwipePreviewLinePreferencesStore()
        let controller = SwipePreviewLinePreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.style, .arrow)
        XCTAssertEqual(controller.snapshot.opacityPercent, 55)
        XCTAssertEqual(controller.snapshot.lengthPoints, 60)
        XCTAssertTrue(controller.snapshot.snapToCardinalAxis)
        XCTAssertTrue(controller.snapshot.fadeOnRelease)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setStyle(.arrow))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setOpacityPercent(150))
        XCTAssertEqual(controller.snapshot.opacityPercent, SwipePreviewLineBounds.maxOpacityPercent)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setOpacityPercent(0))
        XCTAssertEqual(controller.snapshot.opacityPercent, SwipePreviewLineBounds.minOpacityPercent)

        XCTAssertTrue(controller.setLengthPoints(500))
        XCTAssertEqual(controller.snapshot.lengthPoints, SwipePreviewLineBounds.maxLengthPoints)

        XCTAssertTrue(controller.setLengthPoints(5))
        XCTAssertEqual(controller.snapshot.lengthPoints, SwipePreviewLineBounds.minLengthPoints)
    }

    func testClampedDrawLengthCalculation() {
        let off = SwipePreviewLinePreferencesSnapshot(style: .off, lengthPoints: 60)
        XCTAssertEqual(off.clampedDrawLength(dragDistance: 40.0), 0.0, accuracy: 0.0001)

        let arrow = SwipePreviewLinePreferencesSnapshot(style: .arrow, lengthPoints: 60)
        XCTAssertEqual(arrow.clampedDrawLength(dragDistance: 30.0), 30.0, accuracy: 0.0001)
        XCTAssertEqual(arrow.clampedDrawLength(dragDistance: 100.0), 60.0, accuracy: 0.0001)
        XCTAssertEqual(arrow.clampedDrawLength(dragDistance: -10.0), 0.0, accuracy: 0.0001)
        XCTAssertEqual(arrow.clampedDrawLength(dragDistance: .nan), 0.0, accuracy: 0.0001)
        XCTAssertEqual(arrow.clampedDrawLength(dragDistance: .infinity), 0.0, accuracy: 0.0001)
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.swipePreviewLinePreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsSwipePreviewLinePreferencesStore(defaults: defaults)
        let snapshot = SwipePreviewLinePreferencesSnapshot(
            style: .subtleLine,
            opacityPercent: 70,
            lengthPoints: 80,
            snapToCardinalAxis: false,
            fadeOnRelease: false
        )

        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidOpacity = Data(#"{"opacityPercent":10}"#.utf8)
        defaults.set(invalidOpacity, forKey: UserDefaultsSwipePreviewLinePreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidLength = Data(#"{"lengthPoints":200}"#.utf8)
        defaults.set(invalidLength, forKey: UserDefaultsSwipePreviewLinePreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemorySwipePreviewLinePreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = SwipePreviewLinePreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setStyle(.subtleLine))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.style, .arrow)

        XCTAssertTrue(controller.setFadeOnRelease(false))
        XCTAssertNil(controller.error)
        XCTAssertFalse(controller.snapshot.fadeOnRelease)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
