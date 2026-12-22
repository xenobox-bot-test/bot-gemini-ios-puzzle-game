import Foundation
import XCTest
@testable import PuzzleGameCore

final class GameStatusBannerAccessibilityEdgeCasesTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testResolvedBannerPriorityCascadeMapsToExpectedAccessibilityLabels() throws {
        var dismissed: Set<GameStatusBannerKey> = []

        let saveBanner = try XCTUnwrap(GameStatusBanner.resolve(
            hasSaveError: true,
            restoreError: .corruptedData,
            activeDailyDateIdentifier: "2026-12-22",
            dismissedKeys: dismissed
        ))
        let saveView = GameStatusBannerView(banner: saveBanner, onDismiss: {})
        XCTAssertEqual(saveView.accessibilityLabel, "Save error: Could not save your progress.")
        XCTAssertEqual(saveView.dismissButtonAccessibilityLabel, "Dismiss save error")

        dismissed.insert(.saveError)
        let restoreBanner = try XCTUnwrap(GameStatusBanner.resolve(
            hasSaveError: true,
            restoreError: .corruptedData,
            activeDailyDateIdentifier: "2026-12-22",
            dismissedKeys: dismissed
        ))
        let restoreView = GameStatusBannerView(banner: restoreBanner, onDismiss: {})
        XCTAssertEqual(restoreView.accessibilityLabel, "Restore notice: Saved game was corrupted. Started a new game.")
        XCTAssertEqual(restoreView.dismissButtonAccessibilityLabel, "Dismiss restore notice")

        dismissed.insert(.restoreFallback)
        let dailyBanner = try XCTUnwrap(GameStatusBanner.resolve(
            hasSaveError: true,
            restoreError: .corruptedData,
            activeDailyDateIdentifier: "2026-12-22",
            dismissedKeys: dismissed
        ))
        let dailyView = GameStatusBannerView(banner: dailyBanner, onDismiss: {})
        XCTAssertEqual(dailyView.accessibilityLabel, "Daily challenge: Daily Challenge 2026-12-22")
        XCTAssertEqual(dailyView.dismissButtonAccessibilityLabel, "Dismiss daily challenge")

        dismissed.insert(.dailyChallenge)
        XCTAssertNil(GameStatusBanner.resolve(
            hasSaveError: true,
            restoreError: .corruptedData,
            activeDailyDateIdentifier: "2026-12-22",
            dismissedKeys: dismissed
        ))
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testNonDismissibleBannerPreservesAccessibilityLabel() {
        let banner = GameStatusBanner(
            kind: .saveError,
            message: "Disk full.",
            isDismissible: false
        )
        let view = GameStatusBannerView(banner: banner, onDismiss: {})

        XCTAssertEqual(view.accessibilityLabel, "Save error: Disk full.")
        XCTAssertEqual(view.dismissButtonAccessibilityLabel, "Dismiss save error")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testAllRestoreErrorsProduceRestoreNoticeAccessibilityLabels() throws {
        let cases: [(GamePersistenceError, String)] = [
            (.unsupportedSchemaVersion(99), "Saved game version is unsupported. Started a new game."),
            (.corruptedData, "Saved game was corrupted. Started a new game."),
            (.invalidScore(-1), "Saved game was invalid. Started a new game."),
            (.invalidBestScore(-1), "Saved game was invalid. Started a new game."),
            (.invalidBoardSize(expected: 4, actual: 3), "Saved game was invalid. Started a new game.")
        ]

        for (error, expectedMessage) in cases {
            let banner = try XCTUnwrap(GameStatusBanner.resolve(
                hasSaveError: false,
                restoreError: error,
                activeDailyDateIdentifier: nil
            ))
            let view = GameStatusBannerView(banner: banner, onDismiss: {})
            XCTAssertEqual(view.accessibilityLabel, "Restore notice: \(expectedMessage)")
            XCTAssertEqual(view.dismissButtonAccessibilityLabel, "Dismiss restore notice")
        }
    }
    #endif
}
