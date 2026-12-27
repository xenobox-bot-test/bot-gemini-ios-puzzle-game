import XCTest
@testable import PuzzleGameCore

final class BasaltBoardTexturePreferencesTests: XCTestCase {
    func testBoundsClampAndNormalizeNegativeZero() {
        XCTAssertEqual(BasaltBoardTextureBounds.clampReliefDepth(-0.3), 0.0)
        XCTAssertEqual(BasaltBoardTextureBounds.clampReliefDepth(1.5), 1.0)
        XCTAssertEqual(
            BasaltBoardTextureBounds.clampReliefDepth(.nan),
            BasaltBoardTextureBounds.defaultReliefDepth
        )
        XCTAssertEqual(
            BasaltBoardTextureBounds.clampReliefDepth(.infinity),
            BasaltBoardTextureBounds.defaultReliefDepth
        )
        XCTAssertFalse(BasaltBoardTextureBounds.clampReliefDepth(-0.0).sign == .minus)

        XCTAssertEqual(BasaltBoardTextureBounds.clampMossEdgeAmount(-0.1), 0.0)
        XCTAssertEqual(BasaltBoardTextureBounds.clampMossEdgeAmount(2.5), 1.0)
        XCTAssertEqual(
            BasaltBoardTextureBounds.clampMossEdgeAmount(.nan),
            BasaltBoardTextureBounds.defaultMossEdgeAmount
        )
        XCTAssertFalse(BasaltBoardTextureBounds.clampMossEdgeAmount(-0.0).sign == .minus)
    }

    func testShadowContrastAndDampnessReflectionGuards() {
        let enabled = BasaltBoardTexturePreferencesSnapshot(
            stoneGrain: .columnar,
            reliefDepth: 0.7,
            mossEdgeAmount: 0.25,
            dampSheenEnabled: true
        )
        XCTAssertEqual(enabled.effectiveShadowContrast(bevelAngleDegrees: .nan), 0.0)
        XCTAssertEqual(enabled.effectiveShadowContrast(bevelAngleDegrees: .infinity), 0.0)
        XCTAssertGreaterThan(
            enabled.effectiveShadowContrast(bevelAngleDegrees: 75.0),
            enabled.effectiveShadowContrast(bevelAngleDegrees: 10.0)
        )
        XCTAssertEqual(
            enabled.effectiveShadowContrast(bevelAngleDegrees: -45.0),
            enabled.effectiveShadowContrast(bevelAngleDegrees: 45.0),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            enabled.effectiveShadowContrast(bevelAngleDegrees: -120.0),
            enabled.effectiveShadowContrast(bevelAngleDegrees: 90.0),
            accuracy: 0.0001
        )
        XCTAssertGreaterThan(
            enabled.effectiveShadowContrast(bevelAngleDegrees: -45.0),
            enabled.effectiveShadowContrast(bevelAngleDegrees: 0.0)
        )

        XCTAssertEqual(enabled.dampnessReflection(ambientHumidity: .nan), 0.0)
        XCTAssertEqual(enabled.dampnessReflection(ambientHumidity: .infinity), 0.0)
        XCTAssertEqual(enabled.dampnessReflection(ambientHumidity: -0.5), 0.0)
        XCTAssertGreaterThan(enabled.dampnessReflection(ambientHumidity: 0.8), 0.0)
        XCTAssertEqual(
            enabled.dampnessReflection(ambientHumidity: 1.0),
            enabled.dampnessReflection(ambientHumidity: 5.0),
            accuracy: 0.0001
        )

        var disabled = enabled
        disabled.dampSheenEnabled = false
        XCTAssertEqual(disabled.dampnessReflection(ambientHumidity: 0.8), 0.0)
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = BasaltBoardTexturePreferencesSnapshot(
            stoneGrain: .pitted,
            reliefDepth: 0.62,
            mossEdgeAmount: 0.18,
            dampSheenEnabled: true
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(BasaltBoardTexturePreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidRelief = Data(
            #"{"stoneGrain":"fine","reliefDepth":1.2,"mossEdgeAmount":0.2,"dampSheenEnabled":false}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(BasaltBoardTexturePreferencesSnapshot.self, from: invalidRelief)
        )

        let invalidMoss = Data(
            #"{"stoneGrain":"fine","reliefDepth":0.4,"mossEdgeAmount":-0.3,"dampSheenEnabled":false}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(BasaltBoardTexturePreferencesSnapshot.self, from: invalidMoss)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "BasaltBoardTextureTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsBasaltBoardTexturePreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = BasaltBoardTexturePreferencesSnapshot(
            stoneGrain: .columnar,
            reliefDepth: 0.55,
            mossEdgeAmount: 0.4,
            dampSheenEnabled: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsBasaltBoardTexturePreferencesStore.defaultStorageKey)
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
        let store = InMemoryBasaltBoardTexturePreferencesStore()
        let controller = BasaltBoardTexturePreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setStoneGrain(.pitted)
        controller.setReliefDepth(0.85)
        controller.setMossEdgeAmount(0.5)
        controller.setDampSheenEnabled(true)
        XCTAssertEqual(controller.snapshot.stoneGrain, .pitted)
        XCTAssertEqual(controller.snapshot.reliefDepth, 0.85, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.mossEdgeAmount, 0.5, accuracy: 0.0001)
        XCTAssertTrue(controller.snapshot.dampSheenEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setStoneGrain(.columnar)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.stoneGrain, .pitted)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
