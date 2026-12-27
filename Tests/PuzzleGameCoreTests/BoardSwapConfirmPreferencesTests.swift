import XCTest
@testable import PuzzleGameCore

final class BoardSwapConfirmPreferencesTests: XCTestCase {
    func testSnapshotClampingThresholdAndFiniteHoldProgress() {
        let clamped = BoardSwapConfirmPreferencesSnapshot(
            isEnabled: true,
            style: .holdToConfirm,
            holdDurationMs: 5000,
            swapCostThreshold: 1,
            playHapticOnConfirm: false
        )
        XCTAssertEqual(clamped.holdDurationMs, BoardSwapConfirmBounds.maxHoldDurationMs)
        XCTAssertEqual(clamped.swapCostThreshold, BoardSwapConfirmBounds.minSwapCostThreshold)
        XCTAssertTrue(clamped.requiresConfirmation(moveCost: 10))
        XCTAssertFalse(clamped.requiresConfirmation(moveCost: 9))

        let disabled = BoardSwapConfirmPreferencesSnapshot(isEnabled: false, swapCostThreshold: 10)
        XCTAssertFalse(disabled.requiresConfirmation(moveCost: 999))

        let standard = BoardSwapConfirmPreferencesSnapshot(holdDurationMs: 400)
        XCTAssertEqual(standard.holdProgress(elapsedMs: .nan), 0)
        XCTAssertEqual(standard.holdProgress(elapsedMs: .infinity), 0)
        XCTAssertEqual(standard.holdProgress(elapsedMs: -50), 0)
        XCTAssertEqual(standard.holdProgress(elapsedMs: 200), 0.5, accuracy: 0.0001)
        XCTAssertEqual(standard.holdProgress(elapsedMs: 900), 1.0, accuracy: 0.0001)
    }

    func testCodableRoundTripAndValidationErrors() throws {
        let snapshot = BoardSwapConfirmPreferencesSnapshot(
            isEnabled: true,
            style: .doubleTap,
            holdDurationMs: 600,
            swapCostThreshold: 250,
            playHapticOnConfirm: true
        )
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(BoardSwapConfirmPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, snapshot)

        let invalidHold = """
        {"isEnabled":true,"style":"prompt","holdDurationMs":50,"swapCostThreshold":100,"playHapticOnConfirm":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(BoardSwapConfirmPreferencesSnapshot.self, from: invalidHold))

        let invalidThreshold = """
        {"isEnabled":true,"style":"prompt","holdDurationMs":350,"swapCostThreshold":900,"playHapticOnConfirm":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(BoardSwapConfirmPreferencesSnapshot.self, from: invalidThreshold))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "BoardSwapConfirmPreferencesTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsBoardSwapConfirmPreferencesStore(userDefaults: defaults, storageKey: "test.swap")
        XCTAssertEqual(store.load(), .success(nil))

        let custom = BoardSwapConfirmPreferencesSnapshot(
            isEnabled: true,
            style: .holdToConfirm,
            holdDurationMs: 500,
            swapCostThreshold: 150,
            playHapticOnConfirm: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(store.load(), .success(custom))

        defaults.set(Data("corrupt".utf8), forKey: "test.swap")
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testControllerNoOpRecoveryAndReset() {
        let store = InMemoryBoardSwapConfirmPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = BoardSwapConfirmPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setStyle(.prompt))
        XCTAssertEqual(store.saveCount, 0)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setStyle(.doubleTap))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.style, .prompt)

        XCTAssertTrue(controller.setHoldDurationMs(750))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.holdDurationMs, 750)
        XCTAssertEqual(store.saveCount, 1)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
