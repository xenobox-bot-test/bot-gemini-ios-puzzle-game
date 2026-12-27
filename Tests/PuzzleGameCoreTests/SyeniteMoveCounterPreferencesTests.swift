import XCTest
@testable import PuzzleGameCore

final class SyeniteMoveCounterPreferencesTests: XCTestCase {
    func testDefaultValuesAndClamping() {
        let snapshot = SyeniteMoveCounterPreferencesSnapshot.default
        XCTAssertEqual(snapshot.counterFormat, .remaining)
        XCTAssertEqual(snapshot.badgeScale, 1.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.lowMovesThreshold, 5.0, accuracy: 0.0001)
        XCTAssertTrue(snapshot.pulseOnLowMovesEnabled)

        let clampedLow = SyeniteMoveCounterPreferencesSnapshot(
            counterFormat: .elapsed,
            badgeScale: -0.0,
            lowMovesThreshold: -10.0,
            pulseOnLowMovesEnabled: false
        )
        XCTAssertEqual(clampedLow.badgeScale, 0.75, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.lowMovesThreshold, 1.0, accuracy: 0.0001)

        let nonFinite = SyeniteMoveCounterPreferencesSnapshot(
            counterFormat: .both,
            badgeScale: .nan,
            lowMovesThreshold: .infinity,
            pulseOnLowMovesEnabled: true
        )
        XCTAssertEqual(nonFinite.badgeScale, 1.0, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.lowMovesThreshold, 5.0, accuracy: 0.0001)

        let negInfinity = SyeniteMoveCounterPreferencesSnapshot(
            counterFormat: .remaining,
            badgeScale: -.infinity,
            lowMovesThreshold: -.infinity,
            pulseOnLowMovesEnabled: true
        )
        XCTAssertEqual(negInfinity.badgeScale, 1.0, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.lowMovesThreshold, 5.0, accuracy: 0.0001)
    }

    func testEffectiveWidthAndBadgeScaleGuards() {
        let both = SyeniteMoveCounterPreferencesSnapshot(
            counterFormat: .both,
            badgeScale: 1.0,
            lowMovesThreshold: 5.0,
            pulseOnLowMovesEnabled: true
        )
        XCTAssertEqual(both.effectiveWidthPoints(baseWidthPoints: 60.0), 87.0, accuracy: 0.0001)
        XCTAssertEqual(both.effectiveWidthPoints(baseWidthPoints: -0.0), 0.0, accuracy: 0.0001)
        XCTAssertEqual(both.effectiveWidthPoints(baseWidthPoints: -0.0).sign, .plus)
        XCTAssertEqual(both.effectiveWidthPoints(baseWidthPoints: .infinity), 0.0, accuracy: 0.0001)
        XCTAssertEqual(both.effectiveWidthPoints(baseWidthPoints: .nan), 0.0, accuracy: 0.0001)

        XCTAssertEqual(both.effectiveBadgeScale(remainingMoves: 5.0), 1.15, accuracy: 0.0001)
        XCTAssertEqual(both.effectiveBadgeScale(remainingMoves: 6.0), 1.0, accuracy: 0.0001)
        XCTAssertEqual(both.effectiveBadgeScale(remainingMoves: -.infinity), 1.15, accuracy: 0.0001)
        XCTAssertEqual(both.effectiveBadgeScale(remainingMoves: .infinity), 1.0, accuracy: 0.0001)
        XCTAssertEqual(both.effectiveBadgeScale(remainingMoves: .nan), 1.0, accuracy: 0.0001)

        let noPulse = SyeniteMoveCounterPreferencesSnapshot(
            counterFormat: .remaining,
            badgeScale: 1.2,
            lowMovesThreshold: 5.0,
            pulseOnLowMovesEnabled: false
        )
        XCTAssertEqual(noPulse.effectiveBadgeScale(remainingMoves: 1.0), 1.2, accuracy: 0.0001)
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = SyeniteMoveCounterPreferencesSnapshot(
            counterFormat: .both,
            badgeScale: 1.25,
            lowMovesThreshold: 8.0,
            pulseOnLowMovesEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(SyeniteMoveCounterPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidScale = Data(#"{"counterFormat":"remaining","badgeScale":2.5,"lowMovesThreshold":5.0,"pulseOnLowMovesEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(SyeniteMoveCounterPreferencesSnapshot.self, from: invalidScale))

        let invalidThreshold = Data(#"{"counterFormat":"remaining","badgeScale":1.0,"lowMovesThreshold":0.0,"pulseOnLowMovesEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(SyeniteMoveCounterPreferencesSnapshot.self, from: invalidThreshold))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "SyeniteMoveCounterPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsSyeniteMoveCounterPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = SyeniteMoveCounterPreferencesSnapshot(
            counterFormat: .elapsed,
            badgeScale: 1.1,
            lowMovesThreshold: 10.0,
            pulseOnLowMovesEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsSyeniteMoveCounterPreferencesStore.defaultStorageKey)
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
        let store = InMemorySyeniteMoveCounterPreferencesStore()
        let controller = SyeniteMoveCounterPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setCounterFormat(.both)
        controller.setBadgeScale(1.3)
        controller.setLowMovesThreshold(7.0)
        controller.setPulseOnLowMovesEnabled(false)
        XCTAssertEqual(controller.snapshot.counterFormat, .both)
        XCTAssertEqual(controller.snapshot.badgeScale, 1.3, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.lowMovesThreshold, 7.0, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.pulseOnLowMovesEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setCounterFormat(.elapsed)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.counterFormat, .both)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
