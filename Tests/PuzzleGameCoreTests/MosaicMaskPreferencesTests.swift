import XCTest
@testable import PuzzleGameCore

final class MosaicMaskPreferencesTests: XCTestCase {
    func testSnapshotClampsOutOfRangeValues() {
        let low = MosaicMaskPreferencesSnapshot(
            isEnabled: true,
            pattern: .radialFade,
            revealRadiusPoints: 1,
            blurStrengthPercent: 0,
            pauseWhenPaused: true
        )
        XCTAssertEqual(low.revealRadiusPoints, MosaicMaskBounds.minRevealRadiusPoints)
        XCTAssertEqual(low.blurStrengthPercent, MosaicMaskBounds.minBlurStrengthPercent)

        let high = MosaicMaskPreferencesSnapshot(
            isEnabled: true,
            pattern: .spotlight,
            revealRadiusPoints: 500,
            blurStrengthPercent: 100,
            pauseWhenPaused: false
        )
        XCTAssertEqual(high.revealRadiusPoints, MosaicMaskBounds.maxRevealRadiusPoints)
        XCTAssertEqual(high.blurStrengthPercent, MosaicMaskBounds.maxBlurStrengthPercent)
    }

    func testBlurFactorTransitionPausedAndNonFiniteGuards() {
        let snapshot = MosaicMaskPreferencesSnapshot(
            isEnabled: true,
            pattern: .spotlight,
            revealRadiusPoints: 80,
            blurStrengthPercent: 50,
            pauseWhenPaused: true
        )
        XCTAssertEqual(snapshot.blurFactor(distancePoints: 120, isGamePaused: true), 0)
        XCTAssertEqual(snapshot.blurFactor(distancePoints: 60, isGamePaused: false), 0)
        XCTAssertEqual(snapshot.blurFactor(distancePoints: 100, isGamePaused: false), 0.25, accuracy: 1e-9)
        XCTAssertEqual(snapshot.blurFactor(distancePoints: 140, isGamePaused: false), 0.5, accuracy: 1e-9)
        XCTAssertEqual(snapshot.blurFactor(distancePoints: .nan, isGamePaused: false), 0)
        XCTAssertEqual(snapshot.blurFactor(distancePoints: .infinity, isGamePaused: false), 0)
        XCTAssertEqual(snapshot.blurFactor(distancePoints: -5, isGamePaused: false), 0)
    }

    func testCodableRoundTripAndInvalidRangeRejection() throws {
        let original = MosaicMaskPreferencesSnapshot(
            isEnabled: true,
            pattern: .softGrid,
            revealRadiusPoints: 96,
            blurStrengthPercent: 60,
            pauseWhenPaused: false
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(MosaicMaskPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalid = #"{"isEnabled":true,"pattern":"radialFade","revealRadiusPoints":10,"blurStrengthPercent":45,"pauseWhenPaused":true}"#.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(MosaicMaskPreferencesSnapshot.self, from: invalid))
    }

    func testUserDefaultsStorePersistenceAndCorruptionHandling() throws {
        let suiteName = "MosaicMaskPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsMosaicMaskPreferencesStore(userDefaults: defaults)
        XCTAssertNil(try store.load().get())

        let snapshot = MosaicMaskPreferencesSnapshot(
            isEnabled: true,
            pattern: .softGrid,
            revealRadiusPoints: 72,
            blurStrengthPercent: 35,
            pauseWhenPaused: true
        )
        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(try store.load().get(), snapshot)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsMosaicMaskPreferencesStore.defaultStorageKey)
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
        let store = InMemoryMosaicMaskPreferencesStore()
        let controller = MosaicMaskPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setPattern(.spotlight))
        XCTAssertEqual(controller.snapshot.pattern, .spotlight)
        XCTAssertEqual(store.saveCount, 1)

        XCTAssertTrue(controller.setPattern(.spotlight))
        XCTAssertEqual(store.saveCount, 1)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setRevealRadiusPoints(120))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.revealRadiusPoints, MosaicMaskBounds.defaultRevealRadiusPoints)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(store.clearCount, 1)
    }
}
