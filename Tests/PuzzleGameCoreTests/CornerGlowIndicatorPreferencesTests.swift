import XCTest
@testable import PuzzleGameCore

final class CornerGlowIndicatorPreferencesTests: XCTestCase {
    func testSnapshotClampingVisibilityAndFiniteOpacity() {
        let clamped = CornerGlowIndicatorPreferencesSnapshot(
            isEnabled: true,
            style: .ring,
            minHoldMoves: 99,
            opacityPercent: 5,
            pulseOnCornerExit: false
        )
        XCTAssertEqual(clamped.minHoldMoves, CornerGlowIndicatorBounds.maxHoldMoves)
        XCTAssertEqual(clamped.opacityPercent, CornerGlowIndicatorBounds.minOpacityPercent)
        XCTAssertFalse(clamped.isVisible(consecutiveCornerMoves: 19))
        XCTAssertTrue(clamped.isVisible(consecutiveCornerMoves: 20))
        XCTAssertEqual(clamped.resolvedOpacity(consecutiveCornerMoves: .nan), 0)
        XCTAssertEqual(clamped.resolvedOpacity(consecutiveCornerMoves: .infinity), 0)
        XCTAssertEqual(clamped.resolvedOpacity(consecutiveCornerMoves: 19), 0)
        XCTAssertEqual(clamped.resolvedOpacity(consecutiveCornerMoves: 20), 0.2, accuracy: 0.0001)

        let disabled = CornerGlowIndicatorPreferencesSnapshot(isEnabled: false, minHoldMoves: 1)
        XCTAssertFalse(disabled.isVisible(consecutiveCornerMoves: 50))
        XCTAssertEqual(disabled.resolvedOpacity(consecutiveCornerMoves: 50), 0)
    }

    func testCodableRoundTripAndValidationErrors() throws {
        let snapshot = CornerGlowIndicatorPreferencesSnapshot(
            isEnabled: true,
            style: .cornerDot,
            minHoldMoves: 6,
            opacityPercent: 80,
            pulseOnCornerExit: false
        )
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(CornerGlowIndicatorPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, snapshot)

        let invalidHold = """
        {"isEnabled":true,"style":"softGlow","minHoldMoves":0,"opacityPercent":65,"pulseOnCornerExit":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(CornerGlowIndicatorPreferencesSnapshot.self, from: invalidHold))

        let invalidOpacity = """
        {"isEnabled":true,"style":"softGlow","minHoldMoves":3,"opacityPercent":120,"pulseOnCornerExit":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(CornerGlowIndicatorPreferencesSnapshot.self, from: invalidOpacity))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "CornerGlowIndicatorPreferencesTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsCornerGlowIndicatorPreferencesStore(userDefaults: defaults, storageKey: "test.cornerGlow")
        XCTAssertEqual(store.load(), .success(nil))

        let custom = CornerGlowIndicatorPreferencesSnapshot(
            isEnabled: true,
            style: .ring,
            minHoldMoves: 5,
            opacityPercent: 75,
            pulseOnCornerExit: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(store.load(), .success(custom))

        defaults.set(Data("corrupt".utf8), forKey: "test.cornerGlow")
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testControllerNoOpRecoveryAndReset() {
        let store = InMemoryCornerGlowIndicatorPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = CornerGlowIndicatorPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setStyle(.softGlow))
        XCTAssertEqual(store.saveCount, 0)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setStyle(.ring))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.style, .softGlow)

        XCTAssertTrue(controller.setMinHoldMoves(7))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.minHoldMoves, 7)
        XCTAssertEqual(store.saveCount, 1)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
