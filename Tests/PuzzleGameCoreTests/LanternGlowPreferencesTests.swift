import XCTest
@testable import PuzzleGameCore

final class LanternGlowPreferencesTests: XCTestCase {
    func testSnapshotClampsOutOfRangeValues() {
        let low = LanternGlowPreferencesSnapshot(
            isEnabled: true,
            warmth: .soft,
            maxDimPercent: 1,
            rampMinutes: 1,
            preserveTileContrast: true
        )
        XCTAssertEqual(low.maxDimPercent, LanternGlowBounds.minMaxDimPercent)
        XCTAssertEqual(low.rampMinutes, LanternGlowBounds.minRampMinutes)

        let high = LanternGlowPreferencesSnapshot(
            isEnabled: true,
            warmth: .candle,
            maxDimPercent: 99,
            rampMinutes: 240,
            preserveTileContrast: false
        )
        XCTAssertEqual(high.maxDimPercent, LanternGlowBounds.maxMaxDimPercent)
        XCTAssertEqual(high.rampMinutes, LanternGlowBounds.maxRampMinutes)
    }

    func testDimFractionRespectsContrastCapAndNonFiniteInputs() {
        let capped = LanternGlowPreferencesSnapshot(
            isEnabled: true,
            warmth: .candle,
            maxDimPercent: 70,
            rampMinutes: 20,
            preserveTileContrast: true
        )
        XCTAssertEqual(capped.dimFraction(elapsedMinutes: 0), 0)
        XCTAssertEqual(capped.dimFraction(elapsedMinutes: 10), 0.275, accuracy: 1e-9)
        XCTAssertEqual(capped.dimFraction(elapsedMinutes: 30), 0.55, accuracy: 1e-9)
        XCTAssertEqual(capped.dimFraction(elapsedMinutes: .nan), 0)
        XCTAssertEqual(capped.dimFraction(elapsedMinutes: .infinity), 0)
        XCTAssertEqual(capped.dimFraction(elapsedMinutes: -5), 0)

        let uncapped = LanternGlowPreferencesSnapshot(
            isEnabled: true,
            warmth: .amber,
            maxDimPercent: 70,
            rampMinutes: 20,
            preserveTileContrast: false
        )
        XCTAssertEqual(uncapped.dimFraction(elapsedMinutes: 20), 0.70, accuracy: 1e-9)

        let disabled = LanternGlowPreferencesSnapshot(isEnabled: false, maxDimPercent: 70, rampMinutes: 5)
        XCTAssertEqual(disabled.dimFraction(elapsedMinutes: 10), 0)
    }

    func testCodableRoundTripAndInvalidRangeRejection() throws {
        let original = LanternGlowPreferencesSnapshot(
            isEnabled: true,
            warmth: .candle,
            maxDimPercent: 50,
            rampMinutes: 30,
            preserveTileContrast: true
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(LanternGlowPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidDim = #"{"isEnabled":true,"warmth":"amber","maxDimPercent":5,"rampMinutes":20,"preserveTileContrast":true}"#.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(LanternGlowPreferencesSnapshot.self, from: invalidDim))
    }

    func testUserDefaultsStorePersistenceAndCorruptionHandling() throws {
        let suiteName = "LanternGlowPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsLanternGlowPreferencesStore(userDefaults: defaults)
        XCTAssertNil(try store.load().get())

        let snapshot = LanternGlowPreferencesSnapshot(
            isEnabled: true,
            warmth: .soft,
            maxDimPercent: 25,
            rampMinutes: 15,
            preserveTileContrast: false
        )
        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(try store.load().get(), snapshot)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsLanternGlowPreferencesStore.defaultStorageKey)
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
        let store = InMemoryLanternGlowPreferencesStore()
        let controller = LanternGlowPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setWarmth(.candle))
        XCTAssertEqual(controller.snapshot.warmth, .candle)
        XCTAssertEqual(store.saveCount, 1)

        XCTAssertTrue(controller.setWarmth(.candle))
        XCTAssertEqual(store.saveCount, 1)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setMaxDimPercent(60))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.maxDimPercent, LanternGlowBounds.defaultMaxDimPercent)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(store.clearCount, 1)
    }
}
