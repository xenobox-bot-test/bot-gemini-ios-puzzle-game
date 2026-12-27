import XCTest
@testable import PuzzleGameCore

final class AquamarineStageClearPreferencesTests: XCTestCase {
    func testDefaultValuesClampingAndNegativeZero() {
        let snapshot = AquamarineStageClearPreferencesSnapshot.default
        XCTAssertEqual(snapshot.celebrationStyle, .sparkle)
        XCTAssertEqual(snapshot.bannerDuration, 2.4, accuracy: 0.0001)
        XCTAssertEqual(snapshot.shimmerIntensity, 0.75, accuracy: 0.0001)
        XCTAssertFalse(snapshot.autoAdvanceEnabled)

        let zeroed = AquamarineStageClearPreferencesSnapshot(
            celebrationStyle: .calm,
            bannerDuration: -0.0,
            shimmerIntensity: -0.0,
            autoAdvanceEnabled: true
        )
        XCTAssertEqual(zeroed.bannerDuration, 0.8, accuracy: 0.0001)
        XCTAssertEqual(zeroed.shimmerIntensity, 0.0, accuracy: 0.0001)
        XCTAssertFalse(zeroed.shimmerIntensity.sign == .minus)

        let nonFinite = AquamarineStageClearPreferencesSnapshot(
            celebrationStyle: .burst,
            bannerDuration: .nan,
            shimmerIntensity: .infinity,
            autoAdvanceEnabled: true
        )
        XCTAssertEqual(nonFinite.bannerDuration, 2.4, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.shimmerIntensity, 0.75, accuracy: 0.0001)

        let negInfinity = AquamarineStageClearPreferencesSnapshot(
            celebrationStyle: .sparkle,
            bannerDuration: -.infinity,
            shimmerIntensity: -.infinity,
            autoAdvanceEnabled: false
        )
        XCTAssertEqual(negInfinity.bannerDuration, 2.4, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.shimmerIntensity, 0.75, accuracy: 0.0001)
    }

    func testEffectiveShimmerAndAutoAdvanceGuards() {
        let burst = AquamarineStageClearPreferencesSnapshot(
            celebrationStyle: .burst,
            bannerDuration: 2.0,
            shimmerIntensity: 0.8,
            autoAdvanceEnabled: true
        )
        XCTAssertEqual(burst.effectiveShimmer(bonusStars: 0.0, isReduceMotionActive: false), 0.7, accuracy: 0.0001)
        XCTAssertEqual(burst.effectiveShimmer(bonusStars: 3.0, isReduceMotionActive: false), 1.0, accuracy: 0.0001)
        XCTAssertEqual(burst.effectiveShimmer(bonusStars: .infinity, isReduceMotionActive: false), 1.0, accuracy: 0.0001)
        XCTAssertEqual(burst.effectiveShimmer(bonusStars: -.infinity, isReduceMotionActive: false), 0.7, accuracy: 0.0001)
        XCTAssertEqual(burst.effectiveShimmer(bonusStars: .nan, isReduceMotionActive: false), 0.7, accuracy: 0.0001)
        XCTAssertEqual(burst.effectiveShimmer(bonusStars: -0.0, isReduceMotionActive: false), 0.7, accuracy: 0.0001)
        XCTAssertEqual(burst.effectiveShimmer(bonusStars: 3.0, isReduceMotionActive: true), 0.0, accuracy: 0.0001)

        XCTAssertFalse(burst.shouldAutoAdvance(elapsedSeconds: 1.5))
        XCTAssertFalse(burst.shouldAutoAdvance(elapsedSeconds: .nan))
        XCTAssertFalse(burst.shouldAutoAdvance(elapsedSeconds: -.infinity))
        XCTAssertFalse(burst.shouldAutoAdvance(elapsedSeconds: -0.0))
        XCTAssertTrue(burst.shouldAutoAdvance(elapsedSeconds: 2.0))
        XCTAssertTrue(burst.shouldAutoAdvance(elapsedSeconds: .infinity))

        let manual = AquamarineStageClearPreferencesSnapshot(
            celebrationStyle: .calm,
            bannerDuration: 1.0,
            shimmerIntensity: 0.5,
            autoAdvanceEnabled: false
        )
        XCTAssertFalse(manual.shouldAutoAdvance(elapsedSeconds: 10.0))
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = AquamarineStageClearPreferencesSnapshot(
            celebrationStyle: .calm,
            bannerDuration: 3.5,
            shimmerIntensity: 0.6,
            autoAdvanceEnabled: true
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(AquamarineStageClearPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidDuration = Data(#"{"celebrationStyle":"sparkle","bannerDuration":10.0,"shimmerIntensity":0.7,"autoAdvanceEnabled":false}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(AquamarineStageClearPreferencesSnapshot.self, from: invalidDuration))

        let invalidShimmer = Data(#"{"celebrationStyle":"sparkle","bannerDuration":2.4,"shimmerIntensity":1.5,"autoAdvanceEnabled":false}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(AquamarineStageClearPreferencesSnapshot.self, from: invalidShimmer))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "AquamarineStageClearPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsAquamarineStageClearPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = AquamarineStageClearPreferencesSnapshot(
            celebrationStyle: .burst,
            bannerDuration: 4.0,
            shimmerIntensity: 0.9,
            autoAdvanceEnabled: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsAquamarineStageClearPreferencesStore.defaultStorageKey)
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
        let store = InMemoryAquamarineStageClearPreferencesStore()
        let controller = AquamarineStageClearPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setCelebrationStyle(.burst)
        controller.setBannerDuration(3.2)
        controller.setShimmerIntensity(0.85)
        controller.setAutoAdvanceEnabled(true)

        XCTAssertEqual(controller.snapshot.celebrationStyle, .burst)
        XCTAssertEqual(controller.snapshot.bannerDuration, 3.2, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.shimmerIntensity, 0.85, accuracy: 0.0001)
        XCTAssertTrue(controller.snapshot.autoAdvanceEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setBannerDuration(1.5)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.bannerDuration, 3.2, accuracy: 0.0001)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
