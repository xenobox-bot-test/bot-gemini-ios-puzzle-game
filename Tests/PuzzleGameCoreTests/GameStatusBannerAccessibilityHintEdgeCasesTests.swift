import XCTest
@testable import PuzzleGameCore

final class GameStatusBannerAccessibilityHintEdgeCasesTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testDismissButtonHintCascadesAcrossResolvedBannerPriority() {
        var dismissed: Set<GameStatusBannerKey> = []

        let saveBanner = GameStatusBanner.resolve(
            hasSaveError: true,
            restoreError: .corruptedData,
            activeDailyDateIdentifier: "2026-12-23",
            dismissedKeys: dismissed
        )
        XCTAssertNotNil(saveBanner)
        let saveView = GameStatusBannerView(banner: saveBanner!, onDismiss: {
            dismissed.insert(saveBanner!.kind.key)
        })
        XCTAssertEqual(saveView.dismissButtonAccessibilityHint, "Hides the save error banner")
        saveView.onDismiss()
        _ = saveView.body

        let restoreBanner = GameStatusBanner.resolve(
            hasSaveError: true,
            restoreError: .corruptedData,
            activeDailyDateIdentifier: "2026-12-23",
            dismissedKeys: dismissed
        )
        XCTAssertNotNil(restoreBanner)
        let restoreView = GameStatusBannerView(banner: restoreBanner!, onDismiss: {
            dismissed.insert(restoreBanner!.kind.key)
        })
        XCTAssertEqual(restoreView.dismissButtonAccessibilityHint, "Hides the restore notice banner")
        restoreView.onDismiss()
        _ = restoreView.body

        let dailyBanner = GameStatusBanner.resolve(
            hasSaveError: true,
            restoreError: .corruptedData,
            activeDailyDateIdentifier: "2026-12-23",
            dismissedKeys: dismissed
        )
        XCTAssertNotNil(dailyBanner)
        let dailyView = GameStatusBannerView(banner: dailyBanner!, onDismiss: {
            dismissed.insert(dailyBanner!.kind.key)
        })
        XCTAssertEqual(dailyView.dismissButtonAccessibilityHint, "Hides the daily challenge banner")
        dailyView.onDismiss()
        _ = dailyView.body

        XCTAssertNil(
            GameStatusBanner.resolve(
                hasSaveError: true,
                restoreError: .corruptedData,
                activeDailyDateIdentifier: "2026-12-23",
                dismissedKeys: dismissed
            )
        )
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testRestoreNoticeHintConsistentAcrossAllPersistenceErrors() {
        let errors: [GamePersistenceError] = [
            .unsupportedSchemaVersion(99),
            .corruptedData,
            .invalidScore(-1),
            .invalidBestScore(-5),
            .invalidBoardSize(3)
        ]

        for error in errors {
            let banner = GameStatusBanner.resolve(
                hasSaveError: false,
                restoreError: error,
                activeDailyDateIdentifier: nil
            )
            XCTAssertNotNil(banner)
            let view = GameStatusBannerView(banner: banner!, onDismiss: {})
            XCTAssertEqual(view.dismissButtonAccessibilityHint, "Hides the restore notice banner")
            _ = view.body
        }
    }
    #endif
}
