import XCTest
@testable import PuzzleGameCore

final class QuickTipPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryQuickTipPreferencesStore()
        let controller = QuickTipPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertTrue(controller.snapshot.isEnabled)
        XCTAssertEqual(controller.snapshot.frequency, .afterStall)
        XCTAssertEqual(controller.snapshot.stallThresholdMoves, 6)
        XCTAssertEqual(controller.snapshot.maxTipsPerSession, 3)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setFrequency(.afterStall))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setStallThresholdMoves(30))
        XCTAssertEqual(controller.snapshot.stallThresholdMoves, QuickTipBounds.maxStallThresholdMoves)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setStallThresholdMoves(1))
        XCTAssertEqual(controller.snapshot.stallThresholdMoves, QuickTipBounds.minStallThresholdMoves)

        XCTAssertTrue(controller.setMaxTipsPerSession(25))
        XCTAssertEqual(controller.snapshot.maxTipsPerSession, QuickTipBounds.maxMaxTipsPerSession)

        XCTAssertTrue(controller.setMaxTipsPerSession(0))
        XCTAssertEqual(controller.snapshot.maxTipsPerSession, QuickTipBounds.minMaxTipsPerSession)
    }

    func testShouldShowTipMatrix() {
        let afterStall = QuickTipPreferencesSnapshot(isEnabled: true, frequency: .afterStall, stallThresholdMoves: 5, maxTipsPerSession: 2)
        XCTAssertFalse(afterStall.shouldShowTip(movesSinceMerge: 4, tipsShownThisSession: 0, isFirstSession: false))
        XCTAssertTrue(afterStall.shouldShowTip(movesSinceMerge: 5, tipsShownThisSession: 1, isFirstSession: false))
        XCTAssertFalse(afterStall.shouldShowTip(movesSinceMerge: 10, tipsShownThisSession: 2, isFirstSession: true))
        XCTAssertFalse(afterStall.shouldShowTip(movesSinceMerge: 10, tipsShownThisSession: -1, isFirstSession: true))

        let everyMove = QuickTipPreferencesSnapshot(isEnabled: true, frequency: .everyMove, stallThresholdMoves: 8, maxTipsPerSession: 3)
        XCTAssertTrue(everyMove.shouldShowTip(movesSinceMerge: 0, tipsShownThisSession: 0, isFirstSession: false))

        let firstOnly = QuickTipPreferencesSnapshot(isEnabled: true, frequency: .firstSessionOnly, stallThresholdMoves: 4, maxTipsPerSession: 3)
        XCTAssertTrue(firstOnly.shouldShowTip(movesSinceMerge: 4, tipsShownThisSession: 0, isFirstSession: true))
        XCTAssertFalse(firstOnly.shouldShowTip(movesSinceMerge: 4, tipsShownThisSession: 0, isFirstSession: false))
    }

    func testUserDefaultsRoundTripAndCorruptedBoundsDecoding() throws {
        let suiteName = "QuickTipPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "quickTip.test"
        let store = UserDefaultsQuickTipPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = QuickTipPreferencesSnapshot(
            isEnabled: false,
            frequency: .firstSessionOnly,
            stallThresholdMoves: 8,
            maxTipsPerSession: 5
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidStallJSON = """
        {"isEnabled":true,"frequency":"afterStall","stallThresholdMoves":2,"maxTipsPerSession":3}
        """.data(using: .utf8)
        defaults.set(invalidStallJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case QuickTipPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }

        let invalidMaxJSON = """
        {"isEnabled":true,"frequency":"afterStall","stallThresholdMoves":6,"maxTipsPerSession":20}
        """.data(using: .utf8)
        defaults.set(invalidMaxJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case QuickTipPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryQuickTipPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = QuickTipPreferencesController(store: store)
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
