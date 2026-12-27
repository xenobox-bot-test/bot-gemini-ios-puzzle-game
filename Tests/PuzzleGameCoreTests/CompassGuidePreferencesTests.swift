import XCTest
@testable import PuzzleGameCore

final class CompassGuidePreferencesTests: XCTestCase {
    func testSnapshotClampsOutOfRangeValues() {
        let low = CompassGuidePreferencesSnapshot(
            isEnabled: true,
            style: .cardinalDots,
            markerSizePoints: 1,
            fadeDelayMs: 50,
            highlightAvailableOnly: true
        )
        XCTAssertEqual(low.markerSizePoints, CompassGuideBounds.minMarkerSizePoints)
        XCTAssertEqual(low.fadeDelayMs, CompassGuideBounds.minFadeDelayMs)

        let high = CompassGuidePreferencesSnapshot(
            isEnabled: true,
            style: .minimalArcs,
            markerSizePoints: 99,
            fadeDelayMs: 9000,
            highlightAvailableOnly: false
        )
        XCTAssertEqual(high.markerSizePoints, CompassGuideBounds.maxMarkerSizePoints)
        XCTAssertEqual(high.fadeDelayMs, CompassGuideBounds.maxFadeDelayMs)
    }

    func testMarkerOpacityFadeAndNonFiniteInputs() {
        let snapshot = CompassGuidePreferencesSnapshot(
            isEnabled: true,
            style: .edgeTicks,
            markerSizePoints: 14,
            fadeDelayMs: 800,
            highlightAvailableOnly: true
        )
        XCTAssertEqual(snapshot.markerOpacity(idleMs: 400, directionAvailable: false), 0)
        XCTAssertEqual(snapshot.markerOpacity(idleMs: 400, directionAvailable: true), 1.0)
        XCTAssertEqual(snapshot.markerOpacity(idleMs: 1000, directionAvailable: true), 0.5, accuracy: 1e-9)
        XCTAssertEqual(snapshot.markerOpacity(idleMs: 1200, directionAvailable: true), 0)
        XCTAssertEqual(snapshot.markerOpacity(idleMs: .nan, directionAvailable: true), 0)
        XCTAssertEqual(snapshot.markerOpacity(idleMs: .infinity, directionAvailable: true), 0)
        XCTAssertEqual(snapshot.markerOpacity(idleMs: -10, directionAvailable: true), 0)
    }

    func testCodableRoundTripAndInvalidRangeRejection() throws {
        let original = CompassGuidePreferencesSnapshot(
            isEnabled: true,
            style: .minimalArcs,
            markerSizePoints: 18,
            fadeDelayMs: 1200,
            highlightAvailableOnly: false
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(CompassGuidePreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalid = #"{"isEnabled":true,"style":"edgeTicks","markerSizePoints":2,"fadeDelayMs":900,"highlightAvailableOnly":true}"#.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(CompassGuidePreferencesSnapshot.self, from: invalid))
    }

    func testUserDefaultsStorePersistenceAndCorruptionHandling() throws {
        let suiteName = "CompassGuidePreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsCompassGuidePreferencesStore(userDefaults: defaults)
        XCTAssertNil(try store.load().get())

        let snapshot = CompassGuidePreferencesSnapshot(
            isEnabled: true,
            style: .cardinalDots,
            markerSizePoints: 12,
            fadeDelayMs: 600,
            highlightAvailableOnly: true
        )
        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(try store.load().get(), snapshot)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsCompassGuidePreferencesStore.defaultStorageKey)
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
        let store = InMemoryCompassGuidePreferencesStore()
        let controller = CompassGuidePreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setStyle(.minimalArcs))
        XCTAssertEqual(controller.snapshot.style, .minimalArcs)
        XCTAssertEqual(store.saveCount, 1)

        XCTAssertTrue(controller.setStyle(.minimalArcs))
        XCTAssertEqual(store.saveCount, 1)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setMarkerSizePoints(22))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.markerSizePoints, CompassGuideBounds.defaultMarkerSizePoints)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(store.clearCount, 1)
    }
}
