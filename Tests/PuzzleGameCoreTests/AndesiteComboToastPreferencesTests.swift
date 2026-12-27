import XCTest
@testable import PuzzleGameCore

final class AndesiteComboToastPreferencesTests: XCTestCase {
    func testDefaultValuesAndClamping() {
        let snapshot = AndesiteComboToastPreferencesSnapshot.default
        XCTAssertEqual(snapshot.toastPosition, .top)
        XCTAssertEqual(snapshot.durationSeconds, 1.5, accuracy: 0.0001)
        XCTAssertEqual(snapshot.fontScale, 1.0, accuracy: 0.0001)
        XCTAssertTrue(snapshot.showStreakNumberEnabled)

        let clampedLow = AndesiteComboToastPreferencesSnapshot(
            toastPosition: .center,
            durationSeconds: -0.0,
            fontScale: 0.2,
            showStreakNumberEnabled: false
        )
        XCTAssertEqual(clampedLow.durationSeconds, 0.5, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.fontScale, 0.8, accuracy: 0.0001)

        let nonFinite = AndesiteComboToastPreferencesSnapshot(
            toastPosition: .bottom,
            durationSeconds: .nan,
            fontScale: .infinity,
            showStreakNumberEnabled: true
        )
        XCTAssertEqual(nonFinite.durationSeconds, 1.5, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.fontScale, 1.0, accuracy: 0.0001)

        let negInfinity = AndesiteComboToastPreferencesSnapshot(
            toastPosition: .top,
            durationSeconds: -.infinity,
            fontScale: -.infinity,
            showStreakNumberEnabled: true
        )
        XCTAssertEqual(negInfinity.durationSeconds, 1.5, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.fontScale, 1.0, accuracy: 0.0001)
    }

    func testEffectiveDurationAndFontSizeGuards() {
        let toast = AndesiteComboToastPreferencesSnapshot(
            toastPosition: .bottom,
            durationSeconds: 2.0,
            fontScale: 1.25,
            showStreakNumberEnabled: true
        )
        XCTAssertEqual(toast.effectiveDurationSeconds(streakCount: 0.0), 2.0, accuracy: 0.0001)
        XCTAssertEqual(toast.effectiveDurationSeconds(streakCount: 10.0), 2.25, accuracy: 0.0001)
        XCTAssertEqual(toast.effectiveDurationSeconds(streakCount: 20.0), 2.5, accuracy: 0.0001)
        XCTAssertEqual(toast.effectiveDurationSeconds(streakCount: .infinity), 2.5, accuracy: 0.0001)
        XCTAssertEqual(toast.effectiveDurationSeconds(streakCount: -.infinity), 2.0, accuracy: 0.0001)
        XCTAssertEqual(toast.effectiveDurationSeconds(streakCount: .nan), 2.0, accuracy: 0.0001)

        XCTAssertEqual(toast.effectiveFontSizePoints(basePointSize: 16.0), 20.0, accuracy: 0.0001)
        XCTAssertEqual(toast.effectiveFontSizePoints(basePointSize: -0.0), 0.0, accuracy: 0.0001)
        XCTAssertEqual(toast.effectiveFontSizePoints(basePointSize: -0.0).sign, .plus)
        XCTAssertEqual(toast.effectiveFontSizePoints(basePointSize: .infinity), 0.0, accuracy: 0.0001)
        XCTAssertEqual(toast.effectiveFontSizePoints(basePointSize: .nan), 0.0, accuracy: 0.0001)
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = AndesiteComboToastPreferencesSnapshot(
            toastPosition: .center,
            durationSeconds: 2.5,
            fontScale: 1.4,
            showStreakNumberEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(AndesiteComboToastPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidDuration = Data(#"{"toastPosition":"top","durationSeconds":9.0,"fontScale":1.0,"showStreakNumberEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(AndesiteComboToastPreferencesSnapshot.self, from: invalidDuration))

        let invalidScale = Data(#"{"toastPosition":"top","durationSeconds":1.5,"fontScale":3.0,"showStreakNumberEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(AndesiteComboToastPreferencesSnapshot.self, from: invalidScale))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "AndesiteComboToastPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsAndesiteComboToastPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = AndesiteComboToastPreferencesSnapshot(
            toastPosition: .bottom,
            durationSeconds: 3.0,
            fontScale: 1.1,
            showStreakNumberEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsAndesiteComboToastPreferencesStore.defaultStorageKey)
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
        let store = InMemoryAndesiteComboToastPreferencesStore()
        let controller = AndesiteComboToastPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setToastPosition(.bottom)
        controller.setDurationSeconds(2.5)
        controller.setFontScale(1.3)
        controller.setShowStreakNumberEnabled(false)
        XCTAssertEqual(controller.snapshot.toastPosition, .bottom)
        XCTAssertEqual(controller.snapshot.durationSeconds, 2.5, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.fontScale, 1.3, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.showStreakNumberEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setToastPosition(.center)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.toastPosition, .bottom)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
