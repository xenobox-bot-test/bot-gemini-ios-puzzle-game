import XCTest
@testable import PuzzleGameCore

final class OneHandedReachPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryOneHandedReachPreferencesStore()
        let controller = OneHandedReachPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertFalse(controller.snapshot.enabled)
        XCTAssertEqual(controller.snapshot.preferredHand, .auto)
        XCTAssertEqual(controller.snapshot.boardScale, 0.9, accuracy: 0.001)
        XCTAssertEqual(controller.snapshot.verticalShiftFraction, 0.1, accuracy: 0.001)
        XCTAssertTrue(controller.snapshot.compactHUD)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setEnabled(false))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setBoardScale(0.3))
        XCTAssertEqual(controller.snapshot.boardScale, OneHandedReachBounds.minBoardScale, accuracy: 0.001)
        XCTAssertTrue(controller.setVerticalShiftFraction(.nan))
        XCTAssertEqual(controller.snapshot.verticalShiftFraction, 0.1, accuracy: 0.001)
    }

    func testOffsetsAndEffectiveScale() {
        let disabled = OneHandedReachPreferencesSnapshot.default
        XCTAssertEqual(disabled.effectiveBoardScale(), 1.0, accuracy: 0.001)
        XCTAssertEqual(disabled.effectiveHorizontalOffsetPoints(containerWidth: 400), 0.0, accuracy: 0.001)
        XCTAssertEqual(disabled.effectiveVerticalOffsetPoints(containerHeight: 800), 0.0, accuracy: 0.001)

        let leftHanded = OneHandedReachPreferencesSnapshot(
            enabled: true,
            preferredHand: .left,
            boardScale: 0.8,
            verticalShiftFraction: 0.15,
            compactHUD: true
        )
        XCTAssertEqual(leftHanded.effectiveBoardScale(), 0.8, accuracy: 0.001)
        XCTAssertEqual(leftHanded.effectiveHorizontalOffsetPoints(containerWidth: 400), -40.0, accuracy: 0.001)
        XCTAssertEqual(leftHanded.effectiveVerticalOffsetPoints(containerHeight: 800), 120.0, accuracy: 0.001)

        let rightHanded = OneHandedReachPreferencesSnapshot(
            enabled: true,
            preferredHand: .right,
            boardScale: 0.8,
            verticalShiftFraction: 0.15,
            compactHUD: false
        )
        XCTAssertEqual(rightHanded.effectiveHorizontalOffsetPoints(containerWidth: 400), 40.0, accuracy: 0.001)
        XCTAssertEqual(rightHanded.effectiveHorizontalOffsetPoints(containerWidth: .nan), 0.0, accuracy: 0.001)
    }

    func testUserDefaultsRoundTripAndCorruptedScaleDecoding() throws {
        let suiteName = "OneHandedReachPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "oneHandedReach.test"
        let store = UserDefaultsOneHandedReachPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = OneHandedReachPreferencesSnapshot(
            enabled: true,
            preferredHand: .right,
            boardScale: 0.85,
            verticalShiftFraction: 0.2,
            compactHUD: false
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"enabled":true,"preferredHand":"left","boardScale":0.5,"verticalShiftFraction":0.1,"compactHUD":true}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case OneHandedReachPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryOneHandedReachPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = OneHandedReachPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setPreferredHand(.left))
        XCTAssertEqual(controller.snapshot.preferredHand, .auto)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
