import XCTest
@testable import PuzzleGameCore

final class ChertTileFlipPreferencesTests: XCTestCase {
    func testDefaultValuesAndClamping() {
        let snapshot = ChertTileFlipPreferencesSnapshot.default
        XCTAssertEqual(snapshot.flipAxis, .horizontal)
        XCTAssertEqual(snapshot.durationSeconds, 0.28, accuracy: 0.0001)
        XCTAssertEqual(snapshot.perspectiveDepth, 0.5, accuracy: 0.0001)
        XCTAssertTrue(snapshot.respectReduceMotionEnabled)

        let clampedLow = ChertTileFlipPreferencesSnapshot(
            flipAxis: .vertical,
            durationSeconds: -0.0,
            perspectiveDepth: 0.0,
            respectReduceMotionEnabled: false
        )
        XCTAssertEqual(clampedLow.durationSeconds, 0.1, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.perspectiveDepth, 0.1, accuracy: 0.0001)

        let nonFinite = ChertTileFlipPreferencesSnapshot(
            flipAxis: .diagonal,
            durationSeconds: .nan,
            perspectiveDepth: .infinity,
            respectReduceMotionEnabled: true
        )
        XCTAssertEqual(nonFinite.durationSeconds, 0.28, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.perspectiveDepth, 0.5, accuracy: 0.0001)

        let negInfinity = ChertTileFlipPreferencesSnapshot(
            flipAxis: .horizontal,
            durationSeconds: -.infinity,
            perspectiveDepth: -.infinity,
            respectReduceMotionEnabled: true
        )
        XCTAssertEqual(negInfinity.durationSeconds, 0.28, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.perspectiveDepth, 0.5, accuracy: 0.0001)
    }

    func testEffectiveDurationAndPerspectiveGuards() {
        let diagonal = ChertTileFlipPreferencesSnapshot(
            flipAxis: .diagonal,
            durationSeconds: 0.4,
            perspectiveDepth: 0.5,
            respectReduceMotionEnabled: true
        )
        XCTAssertEqual(diagonal.effectiveDurationSeconds(isReduceMotionActive: false), 0.46, accuracy: 0.0001)
        XCTAssertEqual(diagonal.effectiveDurationSeconds(isReduceMotionActive: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(diagonal.effectiveDurationSeconds(isReduceMotionActive: true).sign, .plus)

        XCTAssertEqual(diagonal.effectivePerspectiveDepth(boardScale: 1.0), 0.5, accuracy: 0.0001)
        XCTAssertEqual(diagonal.effectivePerspectiveDepth(boardScale: 0.5), 0.4, accuracy: 0.0001)
        XCTAssertEqual(diagonal.effectivePerspectiveDepth(boardScale: 2.0), 0.7, accuracy: 0.0001)
        XCTAssertEqual(diagonal.effectivePerspectiveDepth(boardScale: .infinity), 0.7, accuracy: 0.0001)
        XCTAssertEqual(diagonal.effectivePerspectiveDepth(boardScale: -.infinity), 0.4, accuracy: 0.0001)
        XCTAssertEqual(diagonal.effectivePerspectiveDepth(boardScale: .nan), 0.5, accuracy: 0.0001)
        XCTAssertEqual(diagonal.effectivePerspectiveDepth(boardScale: -0.0), 0.4, accuracy: 0.0001)
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = ChertTileFlipPreferencesSnapshot(
            flipAxis: .vertical,
            durationSeconds: 0.35,
            perspectiveDepth: 0.75,
            respectReduceMotionEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(ChertTileFlipPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidDuration = Data(#"{"flipAxis":"horizontal","durationSeconds":2.0,"perspectiveDepth":0.5,"respectReduceMotionEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(ChertTileFlipPreferencesSnapshot.self, from: invalidDuration))

        let invalidDepth = Data(#"{"flipAxis":"horizontal","durationSeconds":0.28,"perspectiveDepth":1.5,"respectReduceMotionEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(ChertTileFlipPreferencesSnapshot.self, from: invalidDepth))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "ChertTileFlipPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsChertTileFlipPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = ChertTileFlipPreferencesSnapshot(
            flipAxis: .diagonal,
            durationSeconds: 0.5,
            perspectiveDepth: 0.8,
            respectReduceMotionEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsChertTileFlipPreferencesStore.defaultStorageKey)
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
        let store = InMemoryChertTileFlipPreferencesStore()
        let controller = ChertTileFlipPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setFlipAxis(.diagonal)
        controller.setDurationSeconds(0.45)
        controller.setPerspectiveDepth(0.85)
        controller.setRespectReduceMotionEnabled(false)
        XCTAssertEqual(controller.snapshot.flipAxis, .diagonal)
        XCTAssertEqual(controller.snapshot.durationSeconds, 0.45, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.perspectiveDepth, 0.85, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.respectReduceMotionEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setFlipAxis(.vertical)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.flipAxis, .diagonal)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
