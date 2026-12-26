import Foundation
import XCTest
@testable import PuzzleGameCore

final class SessionTimerModeTests: XCTestCase {
    func testSnapshotFallbackAndControllerTransitions() {
        let fallback = SessionTimerModeSnapshot(countdownMinutes: 99)
        XCTAssertEqual(fallback.countdownMinutes, 5)

        let controller = SessionTimerModeController()
        XCTAssertEqual(controller.snapshot.style, .elapsed)
        XCTAssertFalse(controller.selectStyle(.elapsed))
        XCTAssertTrue(controller.selectStyle(.countdown))
        XCTAssertFalse(controller.setCountdownMinutes(7))
        XCTAssertFalse(controller.setCountdownMinutes(5))
        XCTAssertTrue(controller.setCountdownMinutes(15))
        XCTAssertFalse(controller.setShowSeconds(true))
        XCTAssertTrue(controller.setShowSeconds(false))
        XCTAssertEqual(controller.snapshot.countdownMinutes, 15)
        XCTAssertFalse(controller.snapshot.showSeconds)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() throws {
        let suiteName = "SessionTimerModeTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.session_timer_mode.v1"

        let store = UserDefaultsSessionTimerModeStore(userDefaults: defaults, key: key)
        let controller = SessionTimerModeController(store: store)
        XCTAssertTrue(controller.selectStyle(.countdown))
        XCTAssertTrue(controller.setCountdownMinutes(10))

        let reloaded = SessionTimerModeController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .countdown)
        XCTAssertEqual(reloaded.snapshot.countdownMinutes, 10)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"style":"stopwatch","countdownMinutes":5,"showSeconds":true}"#.utf8),
            Data(#"{"style":"countdown","countdownMinutes":12,"showSeconds":true}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = SessionTimerModeController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectStyle(.hidden))
            XCTAssertFalse(corrupted.setCountdownMinutes(3))
            XCTAssertFalse(corrupted.setShowSeconds(false))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, SessionTimerModeSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesAndErrorBanner() {
        let hiddenCard = SessionTimerModeCardView(snapshot: SessionTimerModeSnapshot(style: .hidden))
        XCTAssertEqual(hiddenCard.visualState, .hidden)
        _ = hiddenCard.body

        var didToggleSeconds = false
        let elapsedCard = SessionTimerModeCardView(
            snapshot: SessionTimerModeSnapshot(style: .elapsed, showSeconds: true),
            onSelectStyle: { _ in },
            onToggleShowSeconds: { didToggleSeconds = true }
        )
        XCTAssertEqual(elapsedCard.visualState, .elapsed)
        elapsedCard.onToggleShowSeconds?()
        XCTAssertTrue(didToggleSeconds)
        _ = elapsedCard.body

        let elapsedMinutesCard = SessionTimerModeCardView(
            snapshot: SessionTimerModeSnapshot(style: .elapsed, showSeconds: false),
            onToggleShowSeconds: {}
        )
        XCTAssertTrue(elapsedMinutesCard.accessibilitySummary.contains("minutes"))
        _ = elapsedMinutesCard.body

        let countdownCard = SessionTimerModeCardView(
            snapshot: SessionTimerModeSnapshot(style: .countdown, countdownMinutes: 10),
            onSelectStyle: { _ in },
            onSelectCountdownMinutes: { _ in }
        )
        XCTAssertEqual(countdownCard.visualState, .countdown)
        XCTAssertTrue(countdownCard.accessibilitySummary.contains("10 minutes"))
        _ = countdownCard.body

        let errorBanner = SessionTimerModeErrorBannerView(error: .corruptedData, onReset: {})
        _ = errorBanner.body
    }
    #endif
}
