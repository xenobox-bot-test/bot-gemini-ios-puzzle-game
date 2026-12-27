import XCTest
@testable import PuzzleGameCore

final class HorizonDriftPreferencesTests: XCTestCase {
    func testSnapshotClampsOutOfRangeValues() {
        let low = HorizonDriftPreferencesSnapshot(
            isEnabled: true,
            axis: .horizontal,
            parallaxPoints: 0,
            dampingPercent: 5,
            respectReduceMotion: true
        )
        XCTAssertEqual(low.parallaxPoints, HorizonDriftBounds.minParallaxPoints)
        XCTAssertEqual(low.dampingPercent, HorizonDriftBounds.minDampingPercent)

        let high = HorizonDriftPreferencesSnapshot(
            isEnabled: true,
            axis: .both,
            parallaxPoints: 100,
            dampingPercent: 200,
            respectReduceMotion: false
        )
        XCTAssertEqual(high.parallaxPoints, HorizonDriftBounds.maxParallaxPoints)
        XCTAssertEqual(high.dampingPercent, HorizonDriftBounds.maxDampingPercent)
    }

    func testOffsetAxisFilteringReduceMotionAndNonFiniteInputs() {
        let both = HorizonDriftPreferencesSnapshot(
            isEnabled: true,
            axis: .both,
            parallaxPoints: 20,
            dampingPercent: 50,
            respectReduceMotion: true
        )
        XCTAssertEqual(both.offset(tiltX: 0.5, tiltY: -2.0, reduceMotionEnabled: false), HorizonDriftOffset(x: 5, y: -10))
        XCTAssertEqual(both.offset(tiltX: 0.5, tiltY: 0.5, reduceMotionEnabled: true), HorizonDriftOffset(x: 0, y: 0))
        XCTAssertEqual(both.offset(tiltX: .nan, tiltY: 0.5, reduceMotionEnabled: false), HorizonDriftOffset(x: 0, y: 0))
        XCTAssertEqual(both.offset(tiltX: .infinity, tiltY: 0.5, reduceMotionEnabled: false), HorizonDriftOffset(x: 0, y: 0))

        let horizontal = HorizonDriftPreferencesSnapshot(isEnabled: true, axis: .horizontal, parallaxPoints: 10, dampingPercent: 80)
        XCTAssertEqual(horizontal.offset(tiltX: 1, tiltY: 1, reduceMotionEnabled: false), HorizonDriftOffset(x: 8, y: 0))

        let vertical = HorizonDriftPreferencesSnapshot(isEnabled: true, axis: .vertical, parallaxPoints: 10, dampingPercent: 80)
        XCTAssertEqual(vertical.offset(tiltX: 1, tiltY: -1, reduceMotionEnabled: false), HorizonDriftOffset(x: 0, y: -8))
    }

    func testCodableRoundTripAndInvalidRangeRejection() throws {
        let original = HorizonDriftPreferencesSnapshot(
            isEnabled: true,
            axis: .vertical,
            parallaxPoints: 14,
            dampingPercent: 75,
            respectReduceMotion: false
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(HorizonDriftPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalid = #"{"isEnabled":true,"axis":"both","parallaxPoints":1,"dampingPercent":65,"respectReduceMotion":true}"#.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(HorizonDriftPreferencesSnapshot.self, from: invalid))
    }

    func testUserDefaultsStorePersistenceAndCorruptionHandling() throws {
        let suiteName = "HorizonDriftPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsHorizonDriftPreferencesStore(userDefaults: defaults)
        XCTAssertNil(try store.load().get())

        let snapshot = HorizonDriftPreferencesSnapshot(
            isEnabled: true,
            axis: .horizontal,
            parallaxPoints: 12,
            dampingPercent: 55,
            respectReduceMotion: true
        )
        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(try store.load().get(), snapshot)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsHorizonDriftPreferencesStore.defaultStorageKey)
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
        let store = InMemoryHorizonDriftPreferencesStore()
        let controller = HorizonDriftPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setAxis(.horizontal))
        XCTAssertEqual(controller.snapshot.axis, .horizontal)
        XCTAssertEqual(store.saveCount, 1)

        XCTAssertTrue(controller.setAxis(.horizontal))
        XCTAssertEqual(store.saveCount, 1)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setParallaxPoints(20))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.parallaxPoints, HorizonDriftBounds.defaultParallaxPoints)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(store.clearCount, 1)
    }
}
