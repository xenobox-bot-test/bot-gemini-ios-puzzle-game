import XCTest
@testable import PuzzleGameCore

final class TileOutlineContrastPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryTileOutlineContrastPreferencesStore()
        let controller = TileOutlineContrastPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertFalse(controller.snapshot.isEnabled)
        XCTAssertEqual(controller.snapshot.strokeWidthPoints, 1.5, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.mode, .auto)
        XCTAssertFalse(controller.snapshot.lowValueTilesOnly)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setMode(.auto))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setStrokeWidthPoints(8.0))
        XCTAssertEqual(controller.snapshot.strokeWidthPoints, TileOutlineContrastBounds.maxStrokeWidthPoints, accuracy: 0.0001)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setStrokeWidthPoints(0.1))
        XCTAssertEqual(controller.snapshot.strokeWidthPoints, TileOutlineContrastBounds.minStrokeWidthPoints, accuracy: 0.0001)

        XCTAssertTrue(controller.setStrokeWidthPoints(.nan))
        XCTAssertEqual(controller.snapshot.strokeWidthPoints, TileOutlineContrastBounds.defaultStrokeWidthPoints, accuracy: 0.0001)
    }

    func testEffectiveStrokeWidth() {
        let disabled = TileOutlineContrastPreferencesSnapshot(isEnabled: false, strokeWidthPoints: 2.5)
        XCTAssertEqual(disabled.effectiveStrokeWidthPoints(forTileValue: 4), 0.0, accuracy: 0.0001)

        let lowOnly = TileOutlineContrastPreferencesSnapshot(
            isEnabled: true,
            strokeWidthPoints: 2.0,
            mode: .dark,
            lowValueTilesOnly: true
        )
        XCTAssertEqual(lowOnly.effectiveStrokeWidthPoints(forTileValue: 2), 2.0, accuracy: 0.0001)
        XCTAssertEqual(lowOnly.effectiveStrokeWidthPoints(forTileValue: 64), 2.0, accuracy: 0.0001)
        XCTAssertEqual(lowOnly.effectiveStrokeWidthPoints(forTileValue: 128), 0.0, accuracy: 0.0001)
        XCTAssertEqual(lowOnly.effectiveStrokeWidthPoints(forTileValue: 0), 0.0, accuracy: 0.0001)
    }

    func testUserDefaultsRoundTripAndCorruptedWidthDecoding() throws {
        let suiteName = "TileOutlineContrastPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "tileOutlineContrast.test"
        let store = UserDefaultsTileOutlineContrastPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = TileOutlineContrastPreferencesSnapshot(
            isEnabled: true,
            strokeWidthPoints: 3.0,
            mode: .adaptive,
            lowValueTilesOnly: true
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"isEnabled":true,"strokeWidthPoints":5.5,"mode":"dark","lowValueTilesOnly":false}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case TileOutlineContrastPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryTileOutlineContrastPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = TileOutlineContrastPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setEnabled(true))
        XCTAssertFalse(controller.snapshot.isEnabled)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
