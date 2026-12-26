import Foundation
import XCTest
@testable import PuzzleGameCore

final class IdleReminderBannerTests: XCTestCase {
    func testSnapshotFallbackTriggerAndControllerTransitions() {
        let fallback = IdleReminderBannerSnapshot(delaySeconds: 45, shownCount: -2)
        XCTAssertEqual(fallback.delaySeconds, 30)
        XCTAssertEqual(fallback.shownCount, 0)
        XCTAssertFalse(fallback.shouldShowReminder(idleDurationSeconds: 29))
        XCTAssertTrue(fallback.shouldShowReminder(idleDurationSeconds: 30))

        let controller = IdleReminderBannerController()
        XCTAssertFalse(controller.setEnabled(true))
        XCTAssertFalse(controller.setDelaySeconds(20))
        XCTAssertFalse(controller.setDelaySeconds(30))

        XCTAssertTrue(controller.setDelaySeconds(60))
        XCTAssertEqual(controller.snapshot.statusLabel, "Idle reminder: 60s")
        XCTAssertTrue(controller.recordReminderShown())
        XCTAssertEqual(controller.snapshot.shownCount, 1)

        XCTAssertTrue(controller.setEnabled(false))
        XCTAssertFalse(controller.snapshot.shouldShowReminder(idleDurationSeconds: 300))
        XCTAssertFalse(controller.recordReminderShown())
        XCTAssertEqual(controller.snapshot.statusLabel, "Idle reminder off")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "IdleReminderBannerTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.idle_reminder_banner.v1"

        let store = UserDefaultsIdleReminderBannerStore(userDefaults: defaults, key: key)
        let controller = IdleReminderBannerController(store: store)
        XCTAssertTrue(controller.setDelaySeconds(15))
        XCTAssertTrue(controller.recordReminderShown())

        let reloaded = IdleReminderBannerController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.delaySeconds, 15)
        XCTAssertEqual(reloaded.snapshot.shownCount, 1)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"isEnabled":true,"delaySeconds":45,"shownCount":0}"#.utf8),
            Data(#"{"isEnabled":true,"delaySeconds":30,"shownCount":-1}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = IdleReminderBannerController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.setEnabled(false))
            XCTAssertFalse(corrupted.setDelaySeconds(120))
            XCTAssertFalse(corrupted.recordReminderShown())
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, IdleReminderBannerSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorView() {
        var didToggle = false
        var selectedDelay: Int?
        let activeCard = IdleReminderBannerCardView(
            snapshot: IdleReminderBannerSnapshot(isEnabled: true, delaySeconds: 30, shownCount: 2),
            onToggleEnabled: { didToggle = true },
            onSelectDelay: { selectedDelay = $0 }
        )
        XCTAssertEqual(activeCard.visualState, .active)
        XCTAssertTrue(activeCard.accessibilitySummary.contains("30 seconds"))
        activeCard.onToggleEnabled?()
        activeCard.onSelectDelay?(60)
        XCTAssertTrue(didToggle)
        XCTAssertEqual(selectedDelay, 60)
        _ = activeCard.body

        let disabledCard = IdleReminderBannerCardView(snapshot: IdleReminderBannerSnapshot(isEnabled: false))
        XCTAssertEqual(disabledCard.visualState, .disabled)
        XCTAssertTrue(disabledCard.accessibilitySummary.contains("turned off"))
        _ = disabledCard.body

        let errorView = IdleReminderBannerErrorView(error: .corruptedData, onReset: {})
        _ = errorView.body
    }
    #endif
}
