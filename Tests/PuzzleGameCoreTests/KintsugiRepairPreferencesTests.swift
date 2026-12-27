import XCTest
@testable import PuzzleGameCore

final class KintsugiRepairPreferencesTests: XCTestCase {
    func testSnapshotClampsOutOfRangeValues() {
        let low = KintsugiRepairPreferencesSnapshot(
            isEnabled: true,
            metal: .gold,
            seamWidthPoints: 0,
            fadeDurationMs: 50,
            persistUntilNextMerge: false
        )
        XCTAssertEqual(low.seamWidthPoints, KintsugiRepairBounds.minSeamWidthPoints)
        XCTAssertEqual(low.fadeDurationMs, KintsugiRepairBounds.minFadeDurationMs)

        let high = KintsugiRepairPreferencesSnapshot(
            isEnabled: true,
            metal: .platinum,
            seamWidthPoints: 20,
            fadeDurationMs: 9000,
            persistUntilNextMerge: true
        )
        XCTAssertEqual(high.seamWidthPoints, KintsugiRepairBounds.maxSeamWidthPoints)
        XCTAssertEqual(high.fadeDurationMs, KintsugiRepairBounds.maxFadeDurationMs)
    }

    func testSeamOpacityFadePersistAndNonFiniteGuards() {
        let fading = KintsugiRepairPreferencesSnapshot(
            isEnabled: true,
            metal: .silver,
            seamWidthPoints: 3,
            fadeDurationMs: 1000,
            persistUntilNextMerge: false
        )
        XCTAssertEqual(fading.seamOpacity(elapsedMs: 0, hasMergedSinceUndo: false), 0.8, accuracy: 1e-9)
        XCTAssertEqual(fading.seamOpacity(elapsedMs: 500, hasMergedSinceUndo: false), 0.4, accuracy: 1e-9)
        XCTAssertEqual(fading.seamOpacity(elapsedMs: 1000, hasMergedSinceUndo: false), 0)
        XCTAssertEqual(fading.seamOpacity(elapsedMs: 1200, hasMergedSinceUndo: false), 0)
        XCTAssertEqual(fading.seamOpacity(elapsedMs: .nan, hasMergedSinceUndo: false), 0)
        XCTAssertEqual(fading.seamOpacity(elapsedMs: .infinity, hasMergedSinceUndo: false), 0)
        XCTAssertEqual(fading.seamOpacity(elapsedMs: -5, hasMergedSinceUndo: false), 0)

        let persistent = KintsugiRepairPreferencesSnapshot(
            isEnabled: true,
            metal: .gold,
            seamWidthPoints: 2,
            fadeDurationMs: 500,
            persistUntilNextMerge: true
        )
        XCTAssertEqual(persistent.seamOpacity(elapsedMs: 5000, hasMergedSinceUndo: false), 0.9, accuracy: 1e-9)
        XCTAssertEqual(persistent.seamOpacity(elapsedMs: -50, hasMergedSinceUndo: false), 0.9, accuracy: 1e-9)
        XCTAssertEqual(persistent.seamOpacity(elapsedMs: .nan, hasMergedSinceUndo: false), 0.9, accuracy: 1e-9)
        XCTAssertEqual(persistent.seamOpacity(elapsedMs: .infinity, hasMergedSinceUndo: false), 0.9, accuracy: 1e-9)
        XCTAssertEqual(persistent.seamOpacity(elapsedMs: 100, hasMergedSinceUndo: true), 0)
    }

    func testCodableRoundTripAndInvalidRangeRejection() throws {
        let original = KintsugiRepairPreferencesSnapshot(
            isEnabled: true,
            metal: .platinum,
            seamWidthPoints: 4,
            fadeDurationMs: 1200,
            persistUntilNextMerge: true
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(KintsugiRepairPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalid = #"{"isEnabled":true,"metal":"gold","seamWidthPoints":0,"fadeDurationMs":900,"persistUntilNextMerge":false}"#.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(KintsugiRepairPreferencesSnapshot.self, from: invalid))
    }

    func testUserDefaultsStorePersistenceAndCorruptionHandling() throws {
        let suiteName = "KintsugiRepairPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsKintsugiRepairPreferencesStore(userDefaults: defaults)
        XCTAssertNil(try store.load().get())

        let snapshot = KintsugiRepairPreferencesSnapshot(
            isEnabled: true,
            metal: .silver,
            seamWidthPoints: 3,
            fadeDurationMs: 1100,
            persistUntilNextMerge: false
        )
        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(try store.load().get(), snapshot)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsKintsugiRepairPreferencesStore.defaultStorageKey)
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
        let store = InMemoryKintsugiRepairPreferencesStore()
        let controller = KintsugiRepairPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setMetal(.platinum))
        XCTAssertEqual(controller.snapshot.metal, .platinum)
        XCTAssertEqual(store.saveCount, 1)

        XCTAssertTrue(controller.setMetal(.platinum))
        XCTAssertEqual(store.saveCount, 1)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setSeamWidthPoints(5))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.seamWidthPoints, KintsugiRepairBounds.defaultSeamWidthPoints)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(store.clearCount, 1)
    }
}
