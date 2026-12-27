import XCTest
@testable import PuzzleGameCore

final class SpinelTileBouncePreferencesTests: XCTestCase {
    func testDefaultValuesClampingAndNegativeZero() {
        let snapshot = SpinelTileBouncePreferencesSnapshot.default
        XCTAssertEqual(snapshot.bounceStyle, .springy)
        XCTAssertEqual(snapshot.bounceHeight, 6.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.dampingFactor, 0.7, accuracy: 0.0001)
        XCTAssertTrue(snapshot.disableOnReduceMotionEnabled)

        let zeroed = SpinelTileBouncePreferencesSnapshot(
            bounceStyle: .gentle,
            bounceHeight: -0.0,
            dampingFactor: -0.0,
            disableOnReduceMotionEnabled: false
        )
        XCTAssertEqual(zeroed.bounceHeight, 0.0, accuracy: 0.0001)
        XCTAssertFalse(zeroed.bounceHeight.sign == .minus)
        XCTAssertEqual(zeroed.dampingFactor, 0.3, accuracy: 0.0001)

        let nonFinite = SpinelTileBouncePreferencesSnapshot(
            bounceStyle: .crisp,
            bounceHeight: .nan,
            dampingFactor: .infinity,
            disableOnReduceMotionEnabled: true
        )
        XCTAssertEqual(nonFinite.bounceHeight, 6.0, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.dampingFactor, 0.7, accuracy: 0.0001)

        let negInfinity = SpinelTileBouncePreferencesSnapshot(
            bounceStyle: .springy,
            bounceHeight: -.infinity,
            dampingFactor: -.infinity,
            disableOnReduceMotionEnabled: true
        )
        XCTAssertEqual(negInfinity.bounceHeight, 6.0, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.dampingFactor, 0.7, accuracy: 0.0001)
    }

    func testEffectiveBounceHeightAndReduceMotionGuards() {
        let springy = SpinelTileBouncePreferencesSnapshot(
            bounceStyle: .springy,
            bounceHeight: 10.0,
            dampingFactor: 0.5,
            disableOnReduceMotionEnabled: true
        )
        XCTAssertEqual(springy.effectiveBounceHeight(dropSpeed: 0.0, isReduceMotionActive: false), 6.0, accuracy: 0.0001)
        XCTAssertEqual(springy.effectiveBounceHeight(dropSpeed: 3.0, isReduceMotionActive: false), 13.2, accuracy: 0.0001)
        XCTAssertEqual(springy.effectiveBounceHeight(dropSpeed: .infinity, isReduceMotionActive: false), 13.2, accuracy: 0.0001)
        XCTAssertEqual(springy.effectiveBounceHeight(dropSpeed: -.infinity, isReduceMotionActive: false), 6.0, accuracy: 0.0001)
        XCTAssertEqual(springy.effectiveBounceHeight(dropSpeed: .nan, isReduceMotionActive: false), 6.0, accuracy: 0.0001)
        XCTAssertEqual(springy.effectiveBounceHeight(dropSpeed: -0.0, isReduceMotionActive: false), 6.0, accuracy: 0.0001)
        XCTAssertEqual(springy.effectiveBounceHeight(dropSpeed: 2.0, isReduceMotionActive: true), 0.0, accuracy: 0.0001)

        XCTAssertTrue(springy.shouldAnimateBounce(isReduceMotionActive: false))
        XCTAssertFalse(springy.shouldAnimateBounce(isReduceMotionActive: true))

        let flat = SpinelTileBouncePreferencesSnapshot(
            bounceStyle: .gentle,
            bounceHeight: 0.0,
            dampingFactor: 0.7,
            disableOnReduceMotionEnabled: false
        )
        XCTAssertFalse(flat.shouldAnimateBounce(isReduceMotionActive: false))
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = SpinelTileBouncePreferencesSnapshot(
            bounceStyle: .crisp,
            bounceHeight: 8.5,
            dampingFactor: 0.8,
            disableOnReduceMotionEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(SpinelTileBouncePreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidHeight = Data(#"{"bounceStyle":"springy","bounceHeight":25.0,"dampingFactor":0.7,"disableOnReduceMotionEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(SpinelTileBouncePreferencesSnapshot.self, from: invalidHeight))

        let invalidDamping = Data(#"{"bounceStyle":"springy","bounceHeight":6.0,"dampingFactor":0.1,"disableOnReduceMotionEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(SpinelTileBouncePreferencesSnapshot.self, from: invalidDamping))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "SpinelTileBouncePreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsSpinelTileBouncePreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = SpinelTileBouncePreferencesSnapshot(
            bounceStyle: .gentle,
            bounceHeight: 12.0,
            dampingFactor: 0.65,
            disableOnReduceMotionEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsSpinelTileBouncePreferencesStore.defaultStorageKey)
        if case .failure(let error) = store.load() {
            XCTAssertEqual(error, .corruptedData)
        } else {
            XCTFail("Expected corruptedData failure.")
        }

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(try? store.load().get(), .default)
    }

    @MainActor
    func testControllerMutationsErrorHandlingAndReset() {
        let store = InMemorySpinelTileBouncePreferencesStore()
        let controller = SpinelTileBouncePreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setBounceStyle(.crisp)
        controller.setBounceHeight(11.0)
        controller.setDampingFactor(0.85)
        controller.setDisableOnReduceMotionEnabled(false)

        XCTAssertEqual(controller.snapshot.bounceStyle, .crisp)
        XCTAssertEqual(controller.snapshot.bounceHeight, 11.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.dampingFactor, 0.85, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.disableOnReduceMotionEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setBounceHeight(3.0)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.bounceHeight, 11.0, accuracy: 0.0001)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
