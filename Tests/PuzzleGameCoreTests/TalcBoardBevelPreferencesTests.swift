import XCTest
@testable import PuzzleGameCore

final class TalcBoardBevelPreferencesTests: XCTestCase {
    func testBoundsClampAndNormalizeNegativeZero() {
        XCTAssertEqual(TalcBoardBevelBounds.clampBevelDepthPoints(-2.0), 0.0)
        XCTAssertEqual(
            TalcBoardBevelBounds.clampBevelDepthPoints(20.0),
            TalcBoardBevelBounds.maxBevelDepthPoints
        )
        XCTAssertEqual(
            TalcBoardBevelBounds.clampBevelDepthPoints(.nan),
            TalcBoardBevelBounds.defaultBevelDepthPoints
        )
        XCTAssertEqual(
            TalcBoardBevelBounds.clampBevelDepthPoints(.infinity),
            TalcBoardBevelBounds.defaultBevelDepthPoints
        )
        XCTAssertFalse(TalcBoardBevelBounds.clampBevelDepthPoints(-0.0).sign == .minus)

        XCTAssertEqual(TalcBoardBevelBounds.clampHighlightOpacity(-0.3), 0.0)
        XCTAssertEqual(TalcBoardBevelBounds.clampHighlightOpacity(1.7), 1.0)
        XCTAssertEqual(
            TalcBoardBevelBounds.clampHighlightOpacity(.nan),
            TalcBoardBevelBounds.defaultHighlightOpacity
        )
        XCTAssertFalse(TalcBoardBevelBounds.clampHighlightOpacity(-0.0).sign == .minus)
    }

    func testEffectiveDepthAndHighlightGuards() {
        let flat = TalcBoardBevelPreferencesSnapshot(bevelEdge: .flat, bevelDepthPoints: 6.0)
        XCTAssertEqual(flat.effectiveDepthPoints(), 0.0)

        let pillowed = TalcBoardBevelPreferencesSnapshot(
            bevelEdge: .pillowed,
            bevelDepthPoints: 4.0,
            highlightOpacity: 0.4,
            syncWithLightingEnabled: true
        )
        XCTAssertEqual(pillowed.effectiveDepthPoints(), 4.0, accuracy: 0.0001)
        XCTAssertEqual(pillowed.effectiveHighlightOpacity(lightIntensity: 1.0), 0.4, accuracy: 0.0001)
        XCTAssertEqual(pillowed.effectiveHighlightOpacity(lightIntensity: .infinity), 0.8, accuracy: 0.0001)
        XCTAssertEqual(pillowed.effectiveHighlightOpacity(lightIntensity: -.infinity), 0.0, accuracy: 0.0001)
        XCTAssertEqual(pillowed.effectiveHighlightOpacity(lightIntensity: .nan), 0.4, accuracy: 0.0001)

        let fixed = TalcBoardBevelPreferencesSnapshot(
            bevelEdge: .mitered,
            bevelDepthPoints: 3.0,
            highlightOpacity: 0.5,
            syncWithLightingEnabled: false
        )
        XCTAssertEqual(fixed.effectiveHighlightOpacity(lightIntensity: 0.1), 0.5, accuracy: 0.0001)
        XCTAssertEqual(fixed.effectiveHighlightOpacity(lightIntensity: 2.0), 0.5, accuracy: 0.0001)
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = TalcBoardBevelPreferencesSnapshot(
            bevelEdge: .pillowed,
            bevelDepthPoints: 5.5,
            highlightOpacity: 0.65,
            syncWithLightingEnabled: false
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(TalcBoardBevelPreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidDepth = Data(
            #"{"bevelEdge":"mitered","bevelDepthPoints":15.0,"highlightOpacity":0.4,"syncWithLightingEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(TalcBoardBevelPreferencesSnapshot.self, from: invalidDepth)
        )

        let invalidOpacity = Data(
            #"{"bevelEdge":"mitered","bevelDepthPoints":3.0,"highlightOpacity":-0.2,"syncWithLightingEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(TalcBoardBevelPreferencesSnapshot.self, from: invalidOpacity)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "TalcBoardBevelTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsTalcBoardBevelPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = TalcBoardBevelPreferencesSnapshot(
            bevelEdge: .flat,
            bevelDepthPoints: 7.0,
            highlightOpacity: 0.35,
            syncWithLightingEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsTalcBoardBevelPreferencesStore.defaultStorageKey)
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
        let store = InMemoryTalcBoardBevelPreferencesStore()
        let controller = TalcBoardBevelPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setBevelEdge(.pillowed)
        controller.setBevelDepthPoints(6.5)
        controller.setHighlightOpacity(0.8)
        controller.setSyncWithLightingEnabled(false)
        XCTAssertEqual(controller.snapshot.bevelEdge, .pillowed)
        XCTAssertEqual(controller.snapshot.bevelDepthPoints, 6.5, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.highlightOpacity, 0.8, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.syncWithLightingEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setBevelEdge(.flat)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.bevelEdge, .pillowed)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
