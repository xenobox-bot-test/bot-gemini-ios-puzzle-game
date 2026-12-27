import XCTest
@testable import PuzzleGameCore

final class PumiceMuteOverlayPreferencesTests: XCTestCase {
    func testDefaultValuesAndClamping() {
        let snapshot = PumiceMuteOverlayPreferencesSnapshot.default
        XCTAssertEqual(snapshot.overlayStyle, .toast)
        XCTAssertEqual(snapshot.displayDurationSeconds, 1.5, accuracy: 0.0001)
        XCTAssertEqual(snapshot.overlayOpacity, 0.85, accuracy: 0.0001)
        XCTAssertTrue(snapshot.showChannelLabelEnabled)

        let clampedLow = PumiceMuteOverlayPreferencesSnapshot(
            overlayStyle: .badge,
            displayDurationSeconds: -0.0,
            overlayOpacity: 0.0,
            showChannelLabelEnabled: false
        )
        XCTAssertEqual(clampedLow.displayDurationSeconds, 0.5, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.overlayOpacity, 0.2, accuracy: 0.0001)

        let nonFinite = PumiceMuteOverlayPreferencesSnapshot(
            overlayStyle: .banner,
            displayDurationSeconds: .nan,
            overlayOpacity: .infinity,
            showChannelLabelEnabled: true
        )
        XCTAssertEqual(nonFinite.displayDurationSeconds, 1.5, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.overlayOpacity, 0.85, accuracy: 0.0001)

        let negInfinity = PumiceMuteOverlayPreferencesSnapshot(
            overlayStyle: .toast,
            displayDurationSeconds: -.infinity,
            overlayOpacity: -.infinity,
            showChannelLabelEnabled: true
        )
        XCTAssertEqual(negInfinity.displayDurationSeconds, 1.5, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.overlayOpacity, 0.85, accuracy: 0.0001)
    }

    func testEffectiveDurationAndOpacityGuards() {
        let banner = PumiceMuteOverlayPreferencesSnapshot(
            overlayStyle: .banner,
            displayDurationSeconds: 2.0,
            overlayOpacity: 0.8,
            showChannelLabelEnabled: true
        )
        XCTAssertEqual(banner.effectiveDisplayDurationSeconds(isReduceMotionActive: false), 2.4, accuracy: 0.0001)
        XCTAssertEqual(banner.effectiveDisplayDurationSeconds(isReduceMotionActive: true), 0.5, accuracy: 0.0001)

        XCTAssertEqual(banner.effectiveOverlayOpacity(ambientBrightness: 0.0), 0.56, accuracy: 0.0001)
        XCTAssertEqual(banner.effectiveOverlayOpacity(ambientBrightness: 1.0), 0.8, accuracy: 0.0001)
        XCTAssertEqual(banner.effectiveOverlayOpacity(ambientBrightness: .infinity), 0.8, accuracy: 0.0001)
        XCTAssertEqual(banner.effectiveOverlayOpacity(ambientBrightness: -.infinity), 0.56, accuracy: 0.0001)
        XCTAssertEqual(banner.effectiveOverlayOpacity(ambientBrightness: .nan), 0.68, accuracy: 0.0001)
        XCTAssertEqual(banner.effectiveOverlayOpacity(ambientBrightness: -0.0), 0.56, accuracy: 0.0001)
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = PumiceMuteOverlayPreferencesSnapshot(
            overlayStyle: .badge,
            displayDurationSeconds: 1.2,
            overlayOpacity: 0.75,
            showChannelLabelEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(PumiceMuteOverlayPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidDuration = Data(#"{"overlayStyle":"toast","displayDurationSeconds":8.0,"overlayOpacity":0.85,"showChannelLabelEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(PumiceMuteOverlayPreferencesSnapshot.self, from: invalidDuration))

        let invalidOpacity = Data(#"{"overlayStyle":"toast","displayDurationSeconds":1.5,"overlayOpacity":1.5,"showChannelLabelEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(PumiceMuteOverlayPreferencesSnapshot.self, from: invalidOpacity))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "PumiceMuteOverlayPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsPumiceMuteOverlayPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = PumiceMuteOverlayPreferencesSnapshot(
            overlayStyle: .banner,
            displayDurationSeconds: 3.0,
            overlayOpacity: 0.9,
            showChannelLabelEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsPumiceMuteOverlayPreferencesStore.defaultStorageKey)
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
        let store = InMemoryPumiceMuteOverlayPreferencesStore()
        let controller = PumiceMuteOverlayPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setOverlayStyle(.banner)
        controller.setDisplayDurationSeconds(2.5)
        controller.setOverlayOpacity(0.95)
        controller.setShowChannelLabelEnabled(false)

        XCTAssertEqual(controller.snapshot.overlayStyle, .banner)
        XCTAssertEqual(controller.snapshot.displayDurationSeconds, 2.5, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.overlayOpacity, 0.95, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.showChannelLabelEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setDisplayDurationSeconds(1.0)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.displayDurationSeconds, 2.5, accuracy: 0.0001)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
