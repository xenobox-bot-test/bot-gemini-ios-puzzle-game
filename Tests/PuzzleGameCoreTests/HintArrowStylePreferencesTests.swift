import XCTest
@testable import PuzzleGameCore

final class HintArrowStylePreferencesTests: XCTestCase {
    func testSnapshotClampingAndFinitePulseOffset() {
        let clamped = HintArrowStylePreferencesSnapshot(
            isEnabled: true,
            shape: .solid,
            strokePoints: 50,
            bounceCycleMs: 100,
            autoHideAfterMove: false
        )
        XCTAssertEqual(clamped.strokePoints, HintArrowStyleBounds.maxStrokePoints)
        XCTAssertEqual(clamped.bounceCycleMs, HintArrowStyleBounds.minBounceCycleMs)
        XCTAssertEqual(clamped.pulseOffset(elapsedMs: .nan), 0)
        XCTAssertEqual(clamped.pulseOffset(elapsedMs: .infinity), 0)
        XCTAssertEqual(clamped.pulseOffset(elapsedMs: -10), 0)
        XCTAssertEqual(clamped.pulseOffset(elapsedMs: 0), 0, accuracy: 0.0001)
        XCTAssertEqual(clamped.effectiveAmplitudePoints(), 6.0, accuracy: 0.0001)
        XCTAssertEqual(clamped.pulseOffset(elapsedMs: 100), 6.0, accuracy: 0.0001)
        XCTAssertEqual(clamped.pulseOffset(elapsedMs: 300), -6.0, accuracy: 0.0001)
        XCTAssertEqual(clamped.pulseOffset(elapsedMs: 200), 0.0)
        XCTAssertFalse(clamped.pulseOffset(elapsedMs: 200).sign == .minus)

        let thin = HintArrowStylePreferencesSnapshot(isEnabled: true, strokePoints: 2, bounceCycleMs: 400)
        XCTAssertEqual(thin.effectiveAmplitudePoints(), 3.0, accuracy: 0.0001)
        XCTAssertEqual(thin.pulseOffset(elapsedMs: 100), 3.0, accuracy: 0.0001)

        let disabled = HintArrowStylePreferencesSnapshot(isEnabled: false, strokePoints: 8)
        XCTAssertEqual(disabled.pulseOffset(elapsedMs: 100), 0)
    }

    func testCodableRoundTripAndValidationErrors() throws {
        let snapshot = HintArrowStylePreferencesSnapshot(
            isEnabled: true,
            shape: .dashed,
            strokePoints: 6,
            bounceCycleMs: 1200,
            autoHideAfterMove: false
        )
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(HintArrowStylePreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, snapshot)

        let invalidStroke = """
        {"isEnabled":true,"shape":"chevron","strokePoints":1,"bounceCycleMs":900,"autoHideAfterMove":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(HintArrowStylePreferencesSnapshot.self, from: invalidStroke))

        let invalidCycle = """
        {"isEnabled":true,"shape":"chevron","strokePoints":4,"bounceCycleMs":5000,"autoHideAfterMove":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(HintArrowStylePreferencesSnapshot.self, from: invalidCycle))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "HintArrowStylePreferencesTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsHintArrowStylePreferencesStore(userDefaults: defaults, storageKey: "test.hintArrow")
        XCTAssertEqual(store.load(), .success(nil))

        let custom = HintArrowStylePreferencesSnapshot(
            isEnabled: true,
            shape: .solid,
            strokePoints: 7,
            bounceCycleMs: 1100,
            autoHideAfterMove: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(store.load(), .success(custom))

        defaults.set(Data("corrupt".utf8), forKey: "test.hintArrow")
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testControllerNoOpRecoveryAndReset() {
        let store = InMemoryHintArrowStylePreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = HintArrowStylePreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setShape(.chevron))
        XCTAssertEqual(store.saveCount, 0)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setShape(.dashed))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.shape, .chevron)

        XCTAssertTrue(controller.setStrokePoints(8))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.strokePoints, 8)
        XCTAssertEqual(store.saveCount, 1)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
