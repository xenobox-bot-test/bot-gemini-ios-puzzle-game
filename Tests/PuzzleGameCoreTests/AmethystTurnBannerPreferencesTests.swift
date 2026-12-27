import XCTest
@testable import PuzzleGameCore

final class AmethystTurnBannerPreferencesTests: XCTestCase {
    func testDefaultValuesClampingAndNegativeZero() {
        let snapshot = AmethystTurnBannerPreferencesSnapshot.default
        XCTAssertEqual(snapshot.bannerStyle, .pill)
        XCTAssertEqual(snapshot.displayDuration, 1.8, accuracy: 0.0001)
        XCTAssertEqual(snapshot.bannerScale, 1.0, accuracy: 0.0001)
        XCTAssertTrue(snapshot.autoDismissEnabled)

        let clampedLow = AmethystTurnBannerPreferencesSnapshot(
            bannerStyle: .compact,
            displayDuration: -0.0,
            bannerScale: -0.0,
            autoDismissEnabled: false
        )
        XCTAssertEqual(clampedLow.displayDuration, 0.5, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.bannerScale, 0.8, accuracy: 0.0001)

        let nonFinite = AmethystTurnBannerPreferencesSnapshot(
            bannerStyle: .ribbon,
            displayDuration: .nan,
            bannerScale: .infinity,
            autoDismissEnabled: true
        )
        XCTAssertEqual(nonFinite.displayDuration, 1.8, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.bannerScale, 1.0, accuracy: 0.0001)

        let negInfinity = AmethystTurnBannerPreferencesSnapshot(
            bannerStyle: .pill,
            displayDuration: -.infinity,
            bannerScale: -.infinity,
            autoDismissEnabled: true
        )
        XCTAssertEqual(negInfinity.displayDuration, 1.8, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.bannerScale, 1.0, accuracy: 0.0001)
    }

    func testEffectiveScaleAndAutoDismissGuards() {
        let ribbon = AmethystTurnBannerPreferencesSnapshot(
            bannerStyle: .ribbon,
            displayDuration: 2.0,
            bannerScale: 1.0,
            autoDismissEnabled: true
        )
        XCTAssertEqual(ribbon.effectiveBannerScale(comboBonus: 0.0, isCompactWidth: false), 1.1, accuracy: 0.0001)
        XCTAssertEqual(ribbon.effectiveBannerScale(comboBonus: 10.0, isCompactWidth: false), 1.32, accuracy: 0.0001)
        XCTAssertEqual(ribbon.effectiveBannerScale(comboBonus: .infinity, isCompactWidth: false), 1.32, accuracy: 0.0001)
        XCTAssertEqual(ribbon.effectiveBannerScale(comboBonus: -.infinity, isCompactWidth: false), 1.1, accuracy: 0.0001)
        XCTAssertEqual(ribbon.effectiveBannerScale(comboBonus: .nan, isCompactWidth: false), 1.1, accuracy: 0.0001)
        XCTAssertEqual(ribbon.effectiveBannerScale(comboBonus: -0.0, isCompactWidth: false), 1.1, accuracy: 0.0001)
        XCTAssertEqual(ribbon.effectiveBannerScale(comboBonus: 0.0, isCompactWidth: true), 0.99, accuracy: 0.0001)

        XCTAssertFalse(ribbon.shouldAutoDismiss(elapsedSeconds: 1.5))
        XCTAssertFalse(ribbon.shouldAutoDismiss(elapsedSeconds: .nan))
        XCTAssertFalse(ribbon.shouldAutoDismiss(elapsedSeconds: -.infinity))
        XCTAssertFalse(ribbon.shouldAutoDismiss(elapsedSeconds: -0.0))
        XCTAssertTrue(ribbon.shouldAutoDismiss(elapsedSeconds: 2.0))
        XCTAssertTrue(ribbon.shouldAutoDismiss(elapsedSeconds: .infinity))

        let persistent = AmethystTurnBannerPreferencesSnapshot(
            bannerStyle: .pill,
            displayDuration: 1.0,
            bannerScale: 1.0,
            autoDismissEnabled: false
        )
        XCTAssertFalse(persistent.shouldAutoDismiss(elapsedSeconds: 10.0))
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = AmethystTurnBannerPreferencesSnapshot(
            bannerStyle: .compact,
            displayDuration: 3.2,
            bannerScale: 1.2,
            autoDismissEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(AmethystTurnBannerPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidDuration = Data(#"{"bannerStyle":"pill","displayDuration":9.0,"bannerScale":1.0,"autoDismissEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(AmethystTurnBannerPreferencesSnapshot.self, from: invalidDuration))

        let invalidScale = Data(#"{"bannerStyle":"pill","displayDuration":2.0,"bannerScale":2.0,"autoDismissEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(AmethystTurnBannerPreferencesSnapshot.self, from: invalidScale))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "AmethystTurnBannerPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsAmethystTurnBannerPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = AmethystTurnBannerPreferencesSnapshot(
            bannerStyle: .ribbon,
            displayDuration: 4.0,
            bannerScale: 1.3,
            autoDismissEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsAmethystTurnBannerPreferencesStore.defaultStorageKey)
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
        let store = InMemoryAmethystTurnBannerPreferencesStore()
        let controller = AmethystTurnBannerPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setBannerStyle(.ribbon)
        controller.setDisplayDuration(3.0)
        controller.setBannerScale(1.25)
        controller.setAutoDismissEnabled(false)

        XCTAssertEqual(controller.snapshot.bannerStyle, .ribbon)
        XCTAssertEqual(controller.snapshot.displayDuration, 3.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.bannerScale, 1.25, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.autoDismissEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setDisplayDuration(1.0)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.displayDuration, 3.0, accuracy: 0.0001)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
