import XCTest
@testable import PuzzleGameCore

final class RhyoliteScoreBannerPreferencesTests: XCTestCase {
    func testDefaultValuesAndClamping() {
        let snapshot = RhyoliteScoreBannerPreferencesSnapshot.default
        XCTAssertEqual(snapshot.bannerStyle, .standard)
        XCTAssertEqual(snapshot.heightPoints, 52.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.backgroundOpacity, 0.9, accuracy: 0.0001)
        XCTAssertTrue(snapshot.animateScoreTicksEnabled)

        let clampedLow = RhyoliteScoreBannerPreferencesSnapshot(
            bannerStyle: .compact,
            heightPoints: -10.0,
            backgroundOpacity: -0.0,
            animateScoreTicksEnabled: false
        )
        XCTAssertEqual(clampedLow.heightPoints, 36.0, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.backgroundOpacity, 0.0, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.backgroundOpacity.sign, .plus)

        let nonFinite = RhyoliteScoreBannerPreferencesSnapshot(
            bannerStyle: .prominent,
            heightPoints: .nan,
            backgroundOpacity: .infinity,
            animateScoreTicksEnabled: true
        )
        XCTAssertEqual(nonFinite.heightPoints, 52.0, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.backgroundOpacity, 0.9, accuracy: 0.0001)

        let negInfinity = RhyoliteScoreBannerPreferencesSnapshot(
            bannerStyle: .standard,
            heightPoints: -.infinity,
            backgroundOpacity: -.infinity,
            animateScoreTicksEnabled: true
        )
        XCTAssertEqual(negInfinity.heightPoints, 52.0, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.backgroundOpacity, 0.9, accuracy: 0.0001)
    }

    func testEffectiveMetricsAndComboMultiplierGuards() {
        let compact = RhyoliteScoreBannerPreferencesSnapshot(
            bannerStyle: .compact,
            heightPoints: 50.0,
            backgroundOpacity: 0.5,
            animateScoreTicksEnabled: true
        )
        XCTAssertEqual(compact.effectiveHeightPoints(), 40.0, accuracy: 0.0001)
        XCTAssertEqual(compact.effectiveBackgroundOpacity(comboMultiplier: 1.0), 0.5, accuracy: 0.0001)
        XCTAssertEqual(compact.effectiveBackgroundOpacity(comboMultiplier: 5.0), 0.65, accuracy: 0.0001)
        XCTAssertEqual(compact.effectiveBackgroundOpacity(comboMultiplier: .nan), 0.5, accuracy: 0.0001)
        XCTAssertEqual(compact.effectiveBackgroundOpacity(comboMultiplier: -.infinity), 0.5, accuracy: 0.0001)
        XCTAssertEqual(compact.effectiveBackgroundOpacity(comboMultiplier: .infinity), 0.65, accuracy: 0.0001)

        let prominent = RhyoliteScoreBannerPreferencesSnapshot(
            bannerStyle: .prominent,
            heightPoints: 80.0,
            backgroundOpacity: 0.0,
            animateScoreTicksEnabled: false
        )
        XCTAssertEqual(prominent.effectiveHeightPoints(), 100.0, accuracy: 0.0001)
        XCTAssertEqual(prominent.effectiveBackgroundOpacity(comboMultiplier: -0.0).sign, .plus)
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = RhyoliteScoreBannerPreferencesSnapshot(
            bannerStyle: .prominent,
            heightPoints: 64.0,
            backgroundOpacity: 0.75,
            animateScoreTicksEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(RhyoliteScoreBannerPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidHeight = Data(#"{"bannerStyle":"standard","heightPoints":120.0,"backgroundOpacity":0.5,"animateScoreTicksEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(RhyoliteScoreBannerPreferencesSnapshot.self, from: invalidHeight))

        let invalidOpacity = Data(#"{"bannerStyle":"standard","heightPoints":52.0,"backgroundOpacity":1.5,"animateScoreTicksEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(RhyoliteScoreBannerPreferencesSnapshot.self, from: invalidOpacity))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "RhyoliteScoreBannerPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsRhyoliteScoreBannerPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = RhyoliteScoreBannerPreferencesSnapshot(
            bannerStyle: .compact,
            heightPoints: 44.0,
            backgroundOpacity: 0.6,
            animateScoreTicksEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsRhyoliteScoreBannerPreferencesStore.defaultStorageKey)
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
        let store = InMemoryRhyoliteScoreBannerPreferencesStore()
        let controller = RhyoliteScoreBannerPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setBannerStyle(.prominent)
        controller.setHeightPoints(72.0)
        controller.setBackgroundOpacity(0.8)
        controller.setAnimateScoreTicksEnabled(false)
        XCTAssertEqual(controller.snapshot.bannerStyle, .prominent)
        XCTAssertEqual(controller.snapshot.heightPoints, 72.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.backgroundOpacity, 0.8, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.animateScoreTicksEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setBannerStyle(.compact)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.bannerStyle, .prominent)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
