import XCTest
@testable import PuzzleGameCore

final class BoardBorderGlowPreferencesTests: XCTestCase {
    func testSnapshotClampingLowPowerAndFiniteOpacity() {
        let clamped = BoardBorderGlowPreferencesSnapshot(
            isEnabled: true,
            style: .reactive,
            intensityPercent: 200,
            comboThreshold: 1,
            disableInLowPowerMode: true
        )
        XCTAssertEqual(clamped.intensityPercent, BoardBorderGlowBounds.maxIntensityPercent)
        XCTAssertEqual(clamped.comboThreshold, BoardBorderGlowBounds.minComboThreshold)
        XCTAssertFalse(clamped.isActive(comboCount: 1, isLowPowerMode: false))
        XCTAssertTrue(clamped.isActive(comboCount: 2, isLowPowerMode: false))
        XCTAssertFalse(clamped.isActive(comboCount: 5, isLowPowerMode: true))

        let reactive = BoardBorderGlowPreferencesSnapshot(
            isEnabled: true,
            style: .reactive,
            intensityPercent: 50,
            comboThreshold: 3,
            disableInLowPowerMode: true
        )
        XCTAssertEqual(reactive.resolvedOpacity(comboCount: .nan, isLowPowerMode: false), 0)
        XCTAssertEqual(reactive.resolvedOpacity(comboCount: .infinity, isLowPowerMode: false), 0)
        XCTAssertEqual(reactive.resolvedOpacity(comboCount: 2, isLowPowerMode: false), 0)
        XCTAssertEqual(reactive.resolvedOpacity(comboCount: 3, isLowPowerMode: false), 0.5, accuracy: 0.0001)
        XCTAssertEqual(reactive.resolvedOpacity(comboCount: 5, isLowPowerMode: false), 0.7, accuracy: 0.0001)
        XCTAssertEqual(reactive.resolvedOpacity(comboCount: 5, isLowPowerMode: true), 0)

        let ambient = BoardBorderGlowPreferencesSnapshot(
            isEnabled: true,
            style: .ambient,
            intensityPercent: 40,
            disableInLowPowerMode: false
        )
        XCTAssertTrue(ambient.isActive(comboCount: 0, isLowPowerMode: true))
        XCTAssertEqual(ambient.resolvedOpacity(comboCount: 0, isLowPowerMode: true), 0.4, accuracy: 0.0001)
    }

    func testCodableRoundTripAndValidationErrors() throws {
        let snapshot = BoardBorderGlowPreferencesSnapshot(
            isEnabled: true,
            style: .breathing,
            intensityPercent: 75,
            comboThreshold: 5,
            disableInLowPowerMode: false
        )
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(BoardBorderGlowPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, snapshot)

        let invalidIntensity = """
        {"isEnabled":true,"style":"ambient","intensityPercent":5,"comboThreshold":3,"disableInLowPowerMode":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(BoardBorderGlowPreferencesSnapshot.self, from: invalidIntensity))

        let invalidCombo = """
        {"isEnabled":true,"style":"ambient","intensityPercent":50,"comboThreshold":20,"disableInLowPowerMode":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(BoardBorderGlowPreferencesSnapshot.self, from: invalidCombo))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "BoardBorderGlowPreferencesTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsBoardBorderGlowPreferencesStore(userDefaults: defaults, storageKey: "test.glow")
        XCTAssertEqual(store.load(), .success(nil))

        let custom = BoardBorderGlowPreferencesSnapshot(
            isEnabled: true,
            style: .ambient,
            intensityPercent: 65,
            comboThreshold: 4,
            disableInLowPowerMode: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(store.load(), .success(custom))

        defaults.set(Data("corrupt".utf8), forKey: "test.glow")
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testControllerNoOpRecoveryAndReset() {
        let store = InMemoryBoardBorderGlowPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = BoardBorderGlowPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setStyle(.reactive))
        XCTAssertEqual(store.saveCount, 0)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setStyle(.breathing))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.style, .reactive)

        XCTAssertTrue(controller.setIntensityPercent(80))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.intensityPercent, 80)
        XCTAssertEqual(store.saveCount, 1)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
