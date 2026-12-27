import XCTest
@testable import PuzzleGameCore

final class SeasonalEventPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemorySeasonalEventPreferencesStore()
        let controller = SeasonalEventPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertTrue(controller.snapshot.participateInEvents)
        XCTAssertFalse(controller.snapshot.autoApplyEventTheme)
        XCTAssertTrue(controller.snapshot.showCountdownBanner)
        XCTAssertEqual(controller.snapshot.endingSoonAlertHours, 24)
        XCTAssertTrue(controller.snapshot.keepEventBadgesAfterEnd)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setParticipateInEvents(true))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setEndingSoonAlertHours(1))
        XCTAssertEqual(controller.snapshot.endingSoonAlertHours, SeasonalEventBounds.minEndingAlertHours)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setEndingSoonAlertHours(200))
        XCTAssertEqual(controller.snapshot.endingSoonAlertHours, SeasonalEventBounds.maxEndingAlertHours)
    }

    func testAlertAndThemeApplicationRules() {
        let active = SeasonalEventPreferencesSnapshot(
            participateInEvents: true,
            autoApplyEventTheme: true,
            showCountdownBanner: true,
            endingSoonAlertHours: 12,
            keepEventBadgesAfterEnd: true
        )
        XCTAssertFalse(active.shouldShowEndingSoonAlert(hoursRemaining: 0))
        XCTAssertTrue(active.shouldShowEndingSoonAlert(hoursRemaining: 12))
        XCTAssertFalse(active.shouldShowEndingSoonAlert(hoursRemaining: 13))
        XCTAssertTrue(active.shouldApplyTheme(eventIsActive: true))
        XCTAssertFalse(active.shouldApplyTheme(eventIsActive: false))

        let optedOut = SeasonalEventPreferencesSnapshot(
            participateInEvents: false,
            autoApplyEventTheme: true,
            showCountdownBanner: false,
            endingSoonAlertHours: 24,
            keepEventBadgesAfterEnd: false
        )
        XCTAssertFalse(optedOut.shouldShowEndingSoonAlert(hoursRemaining: 6))
        XCTAssertFalse(optedOut.shouldApplyTheme(eventIsActive: true))
    }

    func testUserDefaultsRoundTripAndCorruptedHoursDecoding() throws {
        let suiteName = "SeasonalEventPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "seasonalEvent.test"
        let store = UserDefaultsSeasonalEventPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = SeasonalEventPreferencesSnapshot(
            participateInEvents: true,
            autoApplyEventTheme: true,
            showCountdownBanner: false,
            endingSoonAlertHours: 48,
            keepEventBadgesAfterEnd: false
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"participateInEvents":true,"autoApplyEventTheme":false,"showCountdownBanner":true,"endingSoonAlertHours":2,"keepEventBadgesAfterEnd":true}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case SeasonalEventPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemorySeasonalEventPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = SeasonalEventPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setAutoApplyEventTheme(true))
        XCTAssertFalse(controller.snapshot.autoApplyEventTheme)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
