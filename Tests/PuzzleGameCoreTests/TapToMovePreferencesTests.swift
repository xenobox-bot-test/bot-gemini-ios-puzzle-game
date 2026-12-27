import XCTest
@testable import PuzzleGameCore

final class TapToMovePreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryTapToMovePreferencesStore()
        let controller = TapToMovePreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertFalse(controller.snapshot.isEnabled)
        XCTAssertEqual(controller.snapshot.layout, .edgeButtons)
        XCTAssertEqual(controller.snapshot.buttonSizeScale, 1.0, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.requireDoubleTapConfirm)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setLayout(.edgeButtons))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setButtonSizeScale(2.5))
        XCTAssertEqual(controller.snapshot.buttonSizeScale, TapToMoveBounds.maxButtonSizeScale, accuracy: 0.0001)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setButtonSizeScale(0.2))
        XCTAssertEqual(controller.snapshot.buttonSizeScale, TapToMoveBounds.minButtonSizeScale, accuracy: 0.0001)

        XCTAssertTrue(controller.setButtonSizeScale(.nan))
        XCTAssertEqual(controller.snapshot.buttonSizeScale, TapToMoveBounds.defaultButtonSizeScale, accuracy: 0.0001)
    }

    func testEffectiveButtonSizePoints() {
        let disabled = TapToMovePreferencesSnapshot(isEnabled: false, buttonSizeScale: 1.4)
        XCTAssertEqual(disabled.effectiveButtonSizePoints(basePoints: 44), 0, accuracy: 0.0001)

        let enabled = TapToMovePreferencesSnapshot(isEnabled: true, layout: .compassOverlay, buttonSizeScale: 1.25)
        XCTAssertEqual(enabled.effectiveButtonSizePoints(basePoints: 44), 55, accuracy: 0.0001)
        XCTAssertEqual(enabled.effectiveButtonSizePoints(basePoints: 0), 0, accuracy: 0.0001)
        XCTAssertEqual(enabled.effectiveButtonSizePoints(basePoints: -10), 0, accuracy: 0.0001)
        XCTAssertEqual(enabled.effectiveButtonSizePoints(basePoints: .infinity), 0, accuracy: 0.0001)
    }

    func testUserDefaultsRoundTripAndCorruptedScaleDecoding() throws {
        let suiteName = "TapToMovePreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "tapToMove.test"
        let store = UserDefaultsTapToMovePreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = TapToMovePreferencesSnapshot(
            isEnabled: true,
            layout: .compassOverlay,
            buttonSizeScale: 1.3,
            requireDoubleTapConfirm: true
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"isEnabled":true,"layout":"edgeButtons","buttonSizeScale":2.4,"requireDoubleTapConfirm":false}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case TapToMovePreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryTapToMovePreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = TapToMovePreferencesController(store: store)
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
