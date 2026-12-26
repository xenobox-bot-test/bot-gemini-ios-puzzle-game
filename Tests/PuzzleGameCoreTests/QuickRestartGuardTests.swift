import Foundation
import XCTest
@testable import PuzzleGameCore

final class QuickRestartGuardTests: XCTestCase {
    func testSnapshotFallbackAndControllerTransitions() {
        let fallback = QuickRestartGuardSnapshot(minimumScoreThreshold: 777, preventedRestartsCount: -2)
        XCTAssertEqual(fallback.minimumScoreThreshold, 256)
        XCTAssertEqual(fallback.preventedRestartsCount, 0)
        XCTAssertTrue(fallback.shouldConfirmRestart(currentScore: 256))
        XCTAssertFalse(fallback.shouldConfirmRestart(currentScore: 255))

        let controller = QuickRestartGuardController()
        XCTAssertTrue(controller.snapshot.isEnabled)
        XCTAssertFalse(controller.setEnabled(true))
        XCTAssertFalse(controller.setMinimumScoreThreshold(300))
        XCTAssertFalse(controller.setMinimumScoreThreshold(256))
        XCTAssertTrue(controller.setMinimumScoreThreshold(512))
        XCTAssertFalse(controller.snapshot.shouldConfirmRestart(currentScore: 400))
        XCTAssertTrue(controller.snapshot.shouldConfirmRestart(currentScore: 512))

        XCTAssertTrue(controller.recordPreventedRestart())
        XCTAssertEqual(controller.snapshot.preventedRestartsCount, 1)

        XCTAssertTrue(controller.setEnabled(false))
        XCTAssertFalse(controller.snapshot.shouldConfirmRestart(currentScore: 2048))
        XCTAssertFalse(controller.recordPreventedRestart())
        XCTAssertEqual(controller.snapshot.preventedRestartsCount, 1)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() throws {
        let suiteName = "QuickRestartGuardTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.quick_restart_guard.v1"

        let store = UserDefaultsQuickRestartGuardStore(userDefaults: defaults, key: key)
        let controller = QuickRestartGuardController(store: store)
        XCTAssertTrue(controller.setMinimumScoreThreshold(1024))
        XCTAssertTrue(controller.recordPreventedRestart())

        let reloaded = QuickRestartGuardController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.minimumScoreThreshold, 1024)
        XCTAssertEqual(reloaded.snapshot.preventedRestartsCount, 1)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"isEnabled":true,"minimumScoreThreshold":333,"preventedRestartsCount":0}"#.utf8),
            Data(#"{"isEnabled":true,"minimumScoreThreshold":256,"preventedRestartsCount":-1}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = QuickRestartGuardController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.setEnabled(false))
            XCTAssertFalse(corrupted.setMinimumScoreThreshold(128))
            XCTAssertFalse(corrupted.recordPreventedRestart())
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, QuickRestartGuardSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesAndErrorBanner() {
        let activeCard = QuickRestartGuardCardView(
            snapshot: QuickRestartGuardSnapshot(isEnabled: true, minimumScoreThreshold: 512, preventedRestartsCount: 2),
            onToggleEnabled: {},
            onSelectThreshold: { _ in }
        )
        XCTAssertEqual(activeCard.visualState, .active)
        XCTAssertTrue(activeCard.accessibilitySummary.contains("512 points"))
        _ = activeCard.body

        let disabledCard = QuickRestartGuardCardView(
            snapshot: QuickRestartGuardSnapshot(isEnabled: false),
            onToggleEnabled: {}
        )
        XCTAssertEqual(disabledCard.visualState, .disabled)
        _ = disabledCard.body

        let errorBanner = QuickRestartGuardErrorBannerView(error: .corruptedData, onReset: {})
        _ = errorBanner.body
    }
    #endif
}
