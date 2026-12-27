import XCTest
@testable import PuzzleGameCore

final class SwipeFeedbackArrowPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemorySwipeFeedbackArrowPreferencesStore()
        let controller = SwipeFeedbackArrowPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertTrue(controller.snapshot.isEnabled)
        XCTAssertEqual(controller.snapshot.style, .chevron)
        XCTAssertEqual(controller.snapshot.opacity, 0.75, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.fadeDurationMilliseconds, 200)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setStyle(.chevron))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setOpacity(1.5))
        XCTAssertEqual(controller.snapshot.opacity, SwipeFeedbackArrowBounds.maxOpacity, accuracy: 0.0001)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setOpacity(0.0))
        XCTAssertEqual(controller.snapshot.opacity, SwipeFeedbackArrowBounds.minOpacity, accuracy: 0.0001)

        XCTAssertTrue(controller.setOpacity(.nan))
        XCTAssertEqual(controller.snapshot.opacity, SwipeFeedbackArrowBounds.defaultOpacity, accuracy: 0.0001)

        XCTAssertTrue(controller.setFadeDurationMilliseconds(900))
        XCTAssertEqual(controller.snapshot.fadeDurationMilliseconds, SwipeFeedbackArrowBounds.maxFadeDurationMilliseconds)

        XCTAssertTrue(controller.setFadeDurationMilliseconds(10))
        XCTAssertEqual(controller.snapshot.fadeDurationMilliseconds, SwipeFeedbackArrowBounds.minFadeDurationMilliseconds)
    }

    func testEffectiveOpacityAndDuration() {
        let enabled = SwipeFeedbackArrowPreferencesSnapshot(
            isEnabled: true,
            style: .glowTrail,
            opacity: 0.8,
            fadeDurationMilliseconds: 300
        )
        XCTAssertEqual(enabled.effectiveOpacity(reduceMotionEnabled: false), 0.8, accuracy: 0.0001)
        XCTAssertEqual(enabled.effectiveOpacity(reduceMotionEnabled: true), 0.48, accuracy: 0.0001)
        XCTAssertEqual(enabled.effectiveFadeDurationMilliseconds(reduceMotionEnabled: false), 300)
        XCTAssertEqual(enabled.effectiveFadeDurationMilliseconds(reduceMotionEnabled: true), 120)

        let disabled = SwipeFeedbackArrowPreferencesSnapshot(isEnabled: false, opacity: 0.8, fadeDurationMilliseconds: 300)
        XCTAssertEqual(disabled.effectiveOpacity(reduceMotionEnabled: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(disabled.effectiveFadeDurationMilliseconds(reduceMotionEnabled: false), 0)
    }

    func testUserDefaultsRoundTripAndCorruptedDecoding() throws {
        let suiteName = "SwipeFeedbackArrowPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "swipeFeedbackArrow.test"
        let store = UserDefaultsSwipeFeedbackArrowPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = SwipeFeedbackArrowPreferencesSnapshot(
            isEnabled: true,
            style: .solidArrow,
            opacity: 0.5,
            fadeDurationMilliseconds: 240
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidOpacityJSON = """
        {"isEnabled":true,"style":"chevron","opacity":1.4,"fadeDurationMilliseconds":200}
        """.data(using: .utf8)
        defaults.set(invalidOpacityJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case SwipeFeedbackArrowPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }

        let invalidDurationJSON = """
        {"isEnabled":true,"style":"chevron","opacity":0.7,"fadeDurationMilliseconds":600}
        """.data(using: .utf8)
        defaults.set(invalidDurationJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case SwipeFeedbackArrowPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemorySwipeFeedbackArrowPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = SwipeFeedbackArrowPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setEnabled(false))
        XCTAssertTrue(controller.snapshot.isEnabled)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
