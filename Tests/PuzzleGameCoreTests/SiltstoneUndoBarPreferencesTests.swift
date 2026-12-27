import XCTest
@testable import PuzzleGameCore

final class SiltstoneUndoBarPreferencesTests: XCTestCase {
    func testDefaultValuesAndClamping() {
        let snapshot = SiltstoneUndoBarPreferencesSnapshot.default
        XCTAssertEqual(snapshot.barPlacement, .bottom)
        XCTAssertEqual(snapshot.fadeDelaySeconds, 3.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.buttonOpacity, 0.9, accuracy: 0.0001)
        XCTAssertTrue(snapshot.confirmBulkUndoEnabled)

        let clampedLow = SiltstoneUndoBarPreferencesSnapshot(
            barPlacement: .top,
            fadeDelaySeconds: -0.0,
            buttonOpacity: 0.0,
            confirmBulkUndoEnabled: false
        )
        XCTAssertEqual(clampedLow.fadeDelaySeconds, 1.0, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.buttonOpacity, 0.3, accuracy: 0.0001)

        let nonFinite = SiltstoneUndoBarPreferencesSnapshot(
            barPlacement: .floating,
            fadeDelaySeconds: .nan,
            buttonOpacity: .infinity,
            confirmBulkUndoEnabled: true
        )
        XCTAssertEqual(nonFinite.fadeDelaySeconds, 3.0, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.buttonOpacity, 0.9, accuracy: 0.0001)

        let negInfinity = SiltstoneUndoBarPreferencesSnapshot(
            barPlacement: .bottom,
            fadeDelaySeconds: -.infinity,
            buttonOpacity: -.infinity,
            confirmBulkUndoEnabled: true
        )
        XCTAssertEqual(negInfinity.fadeDelaySeconds, 3.0, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.buttonOpacity, 0.9, accuracy: 0.0001)
    }

    func testEffectiveFadeDelayAndOpacityGuards() {
        let bar = SiltstoneUndoBarPreferencesSnapshot(
            barPlacement: .floating,
            fadeDelaySeconds: 4.0,
            buttonOpacity: 0.8,
            confirmBulkUndoEnabled: true
        )
        XCTAssertEqual(bar.effectiveFadeDelaySeconds(historyDepth: 0.0), 4.0, accuracy: 0.0001)
        XCTAssertEqual(bar.effectiveFadeDelaySeconds(historyDepth: 25.0), 4.5, accuracy: 0.0001)
        XCTAssertEqual(bar.effectiveFadeDelaySeconds(historyDepth: .infinity), 4.5, accuracy: 0.0001)
        XCTAssertEqual(bar.effectiveFadeDelaySeconds(historyDepth: -.infinity), 4.0, accuracy: 0.0001)
        XCTAssertEqual(bar.effectiveFadeDelaySeconds(historyDepth: .nan), 4.0, accuracy: 0.0001)

        XCTAssertEqual(bar.effectiveButtonOpacity(isUndoAvailable: true), 0.8, accuracy: 0.0001)
        XCTAssertEqual(bar.effectiveButtonOpacity(isUndoAvailable: false), 0.28, accuracy: 0.0001)
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = SiltstoneUndoBarPreferencesSnapshot(
            barPlacement: .top,
            fadeDelaySeconds: 2.5,
            buttonOpacity: 0.75,
            confirmBulkUndoEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(SiltstoneUndoBarPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidDelay = Data(#"{"barPlacement":"bottom","fadeDelaySeconds":10.0,"buttonOpacity":0.9,"confirmBulkUndoEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(SiltstoneUndoBarPreferencesSnapshot.self, from: invalidDelay))

        let invalidOpacity = Data(#"{"barPlacement":"bottom","fadeDelaySeconds":3.0,"buttonOpacity":0.1,"confirmBulkUndoEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(SiltstoneUndoBarPreferencesSnapshot.self, from: invalidOpacity))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "SiltstoneUndoBarPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsSiltstoneUndoBarPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = SiltstoneUndoBarPreferencesSnapshot(
            barPlacement: .floating,
            fadeDelaySeconds: 5.0,
            buttonOpacity: 0.65,
            confirmBulkUndoEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsSiltstoneUndoBarPreferencesStore.defaultStorageKey)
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
        let store = InMemorySiltstoneUndoBarPreferencesStore()
        let controller = SiltstoneUndoBarPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setBarPlacement(.top)
        controller.setFadeDelaySeconds(4.5)
        controller.setButtonOpacity(0.7)
        controller.setConfirmBulkUndoEnabled(false)
        XCTAssertEqual(controller.snapshot.barPlacement, .top)
        XCTAssertEqual(controller.snapshot.fadeDelaySeconds, 4.5, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.buttonOpacity, 0.7, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.confirmBulkUndoEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setBarPlacement(.floating)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.barPlacement, .top)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
