import XCTest
@testable import PuzzleGameCore

final class MergeFlashPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryMergeFlashPreferencesStore()
        let controller = MergeFlashPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertTrue(controller.snapshot.isEnabled)
        XCTAssertEqual(controller.snapshot.pattern, .softGlow)
        XCTAssertEqual(controller.snapshot.intensity, 0.7, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.minimumTileValue, 16)
        XCTAssertTrue(controller.snapshot.respectReduceMotion)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setPattern(.softGlow))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setIntensity(1.5))
        XCTAssertEqual(controller.snapshot.intensity, MergeFlashBounds.maxIntensity, accuracy: 0.0001)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setIntensity(0.0))
        XCTAssertEqual(controller.snapshot.intensity, MergeFlashBounds.minIntensity, accuracy: 0.0001)

        XCTAssertTrue(controller.setIntensity(.nan))
        XCTAssertEqual(controller.snapshot.intensity, MergeFlashBounds.defaultIntensity, accuracy: 0.0001)

        XCTAssertTrue(controller.setMinimumTileValue(4096))
        XCTAssertEqual(controller.snapshot.minimumTileValue, MergeFlashBounds.maxMinimumTileValue)

        XCTAssertTrue(controller.setMinimumTileValue(2))
        XCTAssertEqual(controller.snapshot.minimumTileValue, MergeFlashBounds.minMinimumTileValue)
    }

    func testFlashGatingAndReduceMotionIntensity() {
        let glow = MergeFlashPreferencesSnapshot(
            isEnabled: true,
            pattern: .softGlow,
            intensity: 0.8,
            minimumTileValue: 32,
            respectReduceMotion: true
        )
        XCTAssertFalse(glow.shouldFlash(mergedTileValue: 16))
        XCTAssertTrue(glow.shouldFlash(mergedTileValue: 32))
        XCTAssertEqual(glow.effectiveIntensity(mergedTileValue: 64, reduceMotionEnabled: false), 0.8, accuracy: 0.0001)
        XCTAssertEqual(glow.effectiveIntensity(mergedTileValue: 64, reduceMotionEnabled: true), 0.4, accuracy: 0.0001)

        let halo = MergeFlashPreferencesSnapshot(
            isEnabled: true,
            pattern: .expandingHalo,
            intensity: 0.9,
            minimumTileValue: 16,
            respectReduceMotion: true
        )
        XCTAssertTrue(halo.shouldFlash(mergedTileValue: 64, reduceMotionEnabled: false))
        XCTAssertFalse(halo.shouldFlash(mergedTileValue: 64, reduceMotionEnabled: true))
        XCTAssertEqual(halo.effectiveIntensity(mergedTileValue: 64, reduceMotionEnabled: true), 0.0, accuracy: 0.0001)
    }

    func testUserDefaultsRoundTripAndCorruptedDecoding() throws {
        let suiteName = "MergeFlashPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "mergeFlash.test"
        let store = UserDefaultsMergeFlashPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = MergeFlashPreferencesSnapshot(
            isEnabled: true,
            pattern: .crispFlash,
            intensity: 0.5,
            minimumTileValue: 64,
            respectReduceMotion: false
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidIntensityJSON = """
        {"isEnabled":true,"pattern":"softGlow","intensity":1.5,"minimumTileValue":16,"respectReduceMotion":true}
        """.data(using: .utf8)
        defaults.set(invalidIntensityJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case MergeFlashPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }

        let invalidMinimumJSON = """
        {"isEnabled":true,"pattern":"softGlow","intensity":0.7,"minimumTileValue":2,"respectReduceMotion":true}
        """.data(using: .utf8)
        defaults.set(invalidMinimumJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case MergeFlashPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryMergeFlashPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = MergeFlashPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setRespectReduceMotion(false))
        XCTAssertTrue(controller.snapshot.respectReduceMotion)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
