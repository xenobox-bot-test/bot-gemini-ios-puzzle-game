import XCTest
@testable import PuzzleGameCore

final class DolomiteTimerRingPreferencesTests: XCTestCase {
    func testDefaultValuesAndClamping() {
        let snapshot = DolomiteTimerRingPreferencesSnapshot.default
        XCTAssertEqual(snapshot.ringThickness, .medium)
        XCTAssertEqual(snapshot.diameterPoints, 48.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.warningFraction, 0.2, accuracy: 0.0001)
        XCTAssertTrue(snapshot.showNumericSecondsEnabled)

        let clampedLow = DolomiteTimerRingPreferencesSnapshot(
            ringThickness: .thin,
            diameterPoints: -0.0,
            warningFraction: 0.0,
            showNumericSecondsEnabled: false
        )
        XCTAssertEqual(clampedLow.diameterPoints, 28.0, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.warningFraction, 0.05, accuracy: 0.0001)

        let nonFinite = DolomiteTimerRingPreferencesSnapshot(
            ringThickness: .bold,
            diameterPoints: .nan,
            warningFraction: .infinity,
            showNumericSecondsEnabled: true
        )
        XCTAssertEqual(nonFinite.diameterPoints, 48.0, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.warningFraction, 0.2, accuracy: 0.0001)

        let negInfinity = DolomiteTimerRingPreferencesSnapshot(
            ringThickness: .medium,
            diameterPoints: -.infinity,
            warningFraction: -.infinity,
            showNumericSecondsEnabled: true
        )
        XCTAssertEqual(negInfinity.diameterPoints, 48.0, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.warningFraction, 0.2, accuracy: 0.0001)
    }

    func testEffectiveStrokeWidthAndWarningStateGuards() {
        let bold = DolomiteTimerRingPreferencesSnapshot(
            ringThickness: .bold,
            diameterPoints: 96.0,
            warningFraction: 0.25,
            showNumericSecondsEnabled: true
        )
        XCTAssertEqual(bold.effectiveStrokeWidthPoints(baseStrokePoints: 4.0), 10.8, accuracy: 0.0001)
        XCTAssertEqual(bold.effectiveStrokeWidthPoints(baseStrokePoints: -0.0), 0.0, accuracy: 0.0001)
        XCTAssertEqual(bold.effectiveStrokeWidthPoints(baseStrokePoints: -0.0).sign, .plus)
        XCTAssertEqual(bold.effectiveStrokeWidthPoints(baseStrokePoints: .infinity), 0.0, accuracy: 0.0001)
        XCTAssertEqual(bold.effectiveStrokeWidthPoints(baseStrokePoints: .nan), 0.0, accuracy: 0.0001)

        XCTAssertTrue(bold.isWarningState(remainingFraction: 0.25))
        XCTAssertFalse(bold.isWarningState(remainingFraction: 0.26))
        XCTAssertTrue(bold.isWarningState(remainingFraction: -0.0))
        XCTAssertTrue(bold.isWarningState(remainingFraction: -.infinity))
        XCTAssertFalse(bold.isWarningState(remainingFraction: .infinity))
        XCTAssertFalse(bold.isWarningState(remainingFraction: .nan))
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = DolomiteTimerRingPreferencesSnapshot(
            ringThickness: .bold,
            diameterPoints: 64.0,
            warningFraction: 0.3,
            showNumericSecondsEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(DolomiteTimerRingPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidDiameter = Data(#"{"ringThickness":"medium","diameterPoints":120.0,"warningFraction":0.2,"showNumericSecondsEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(DolomiteTimerRingPreferencesSnapshot.self, from: invalidDiameter))

        let invalidWarning = Data(#"{"ringThickness":"medium","diameterPoints":48.0,"warningFraction":0.9,"showNumericSecondsEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(DolomiteTimerRingPreferencesSnapshot.self, from: invalidWarning))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "DolomiteTimerRingPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsDolomiteTimerRingPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = DolomiteTimerRingPreferencesSnapshot(
            ringThickness: .thin,
            diameterPoints: 36.0,
            warningFraction: 0.15,
            showNumericSecondsEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsDolomiteTimerRingPreferencesStore.defaultStorageKey)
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
        let store = InMemoryDolomiteTimerRingPreferencesStore()
        let controller = DolomiteTimerRingPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setRingThickness(.bold)
        controller.setDiameterPoints(72.0)
        controller.setWarningFraction(0.35)
        controller.setShowNumericSecondsEnabled(false)
        XCTAssertEqual(controller.snapshot.ringThickness, .bold)
        XCTAssertEqual(controller.snapshot.diameterPoints, 72.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.warningFraction, 0.35, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.showNumericSecondsEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setRingThickness(.thin)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.ringThickness, .bold)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
