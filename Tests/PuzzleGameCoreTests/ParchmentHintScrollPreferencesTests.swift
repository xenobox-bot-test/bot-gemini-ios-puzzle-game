import XCTest
@testable import PuzzleGameCore

final class ParchmentHintScrollPreferencesTests: XCTestCase {
    func testBoundsClampAndNonFiniteFallback() {
        XCTAssertEqual(
            ParchmentHintScrollBounds.clampUnrollSpeed(0.05),
            ParchmentHintScrollBounds.minUnrollSpeed
        )
        XCTAssertEqual(
            ParchmentHintScrollBounds.clampUnrollSpeed(4.5),
            ParchmentHintScrollBounds.maxUnrollSpeed
        )
        XCTAssertEqual(
            ParchmentHintScrollBounds.clampUnrollSpeed(.nan),
            ParchmentHintScrollBounds.defaultUnrollSpeed
        )
        XCTAssertEqual(
            ParchmentHintScrollBounds.clampUnrollSpeed(.infinity),
            ParchmentHintScrollBounds.defaultUnrollSpeed
        )

        XCTAssertEqual(
            ParchmentHintScrollBounds.clampInkOpacity(-0.2),
            ParchmentHintScrollBounds.minInkOpacity
        )
        XCTAssertEqual(
            ParchmentHintScrollBounds.clampInkOpacity(2.0),
            ParchmentHintScrollBounds.maxInkOpacity
        )
        XCTAssertEqual(
            ParchmentHintScrollBounds.clampInkOpacity(.nan),
            ParchmentHintScrollBounds.defaultInkOpacity
        )
    }

    func testUnrollDurationAndLegibilityGuards() {
        let withSeal = ParchmentHintScrollPreferencesSnapshot(
            paperStock: .ivory,
            unrollSpeed: 1.0,
            inkOpacity: 0.9,
            waxSealEnabled: true
        )
        XCTAssertEqual(withSeal.unrollDurationSeconds(lineCount: 0), 0.0)
        XCTAssertEqual(withSeal.unrollDurationSeconds(lineCount: -5), 0.0)
        XCTAssertEqual(
            withSeal.unrollDurationSeconds(lineCount: 20),
            withSeal.unrollDurationSeconds(lineCount: 999),
            accuracy: 0.0001
        )

        var withoutSeal = withSeal
        withoutSeal.waxSealEnabled = false
        XCTAssertGreaterThan(
            withSeal.unrollDurationSeconds(lineCount: 5),
            withoutSeal.unrollDurationSeconds(lineCount: 5)
        )

        XCTAssertEqual(withSeal.legibilityScore(textScale: 0.0), 0.0)
        XCTAssertEqual(withSeal.legibilityScore(textScale: -1.0), 0.0)
        XCTAssertEqual(withSeal.legibilityScore(textScale: .nan), 0.0)
        XCTAssertEqual(withSeal.legibilityScore(textScale: .infinity), 0.0)
        XCTAssertGreaterThan(
            withSeal.legibilityScore(textScale: 2.0),
            withSeal.legibilityScore(textScale: 0.5)
        )
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = ParchmentHintScrollPreferencesSnapshot(
            paperStock: .aged,
            unrollSpeed: 1.5,
            inkOpacity: 0.65,
            waxSealEnabled: false
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(ParchmentHintScrollPreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidSpeed = Data(
            #"{"paperStock":"ivory","unrollSpeed":0.1,"inkOpacity":0.8,"waxSealEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(ParchmentHintScrollPreferencesSnapshot.self, from: invalidSpeed)
        )

        let invalidOpacity = Data(
            #"{"paperStock":"ivory","unrollSpeed":1.0,"inkOpacity":1.5,"waxSealEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(ParchmentHintScrollPreferencesSnapshot.self, from: invalidOpacity)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "ParchmentHintScrollTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsParchmentHintScrollPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = ParchmentHintScrollPreferencesSnapshot(
            paperStock: .linen,
            unrollSpeed: 1.25,
            inkOpacity: 0.7,
            waxSealEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsParchmentHintScrollPreferencesStore.defaultStorageKey)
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
        let store = InMemoryParchmentHintScrollPreferencesStore()
        let controller = ParchmentHintScrollPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setPaperStock(.aged)
        controller.setUnrollSpeed(1.75)
        controller.setInkOpacity(0.55)
        controller.setWaxSealEnabled(false)
        XCTAssertEqual(controller.snapshot.paperStock, .aged)
        XCTAssertEqual(controller.snapshot.unrollSpeed, 1.75, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.inkOpacity, 0.55, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.waxSealEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setPaperStock(.linen)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.paperStock, .aged)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
