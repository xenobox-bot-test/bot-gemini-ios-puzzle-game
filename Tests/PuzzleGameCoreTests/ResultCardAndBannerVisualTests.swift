import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
final class ResultCardAndBannerVisualTests: XCTestCase {
    func testResultCardOutcomeBadgeAndBorderAcrossStates() {
        let wonBest = GameResultSummary(
            outcome: .won,
            score: 5000,
            bestScore: 5000,
            highestTile: 2048,
            boardSizeLabel: "4×4",
            bestCombo: 4,
            totalMoves: 120,
            totalMerges: 90
        )
        let wonCard = GameResultSummaryCardView(summary: wonBest)
        XCTAssertEqual(wonCard.outcomeBadgeText, "Victory")
        XCTAssertEqual(wonCard.cardBorderColor, Color.orange.opacity(0.6))
        XCTAssertEqual(wonCard.cardBorderWidth, 1.5)

        let gameOver = GameResultSummary(
            outcome: .gameOver,
            score: 1200,
            bestScore: 5000,
            highestTile: 256,
            boardSizeLabel: "4×4",
            bestCombo: 2,
            totalMoves: 60,
            totalMerges: 40
        )
        let gameOverCard = GameResultSummaryCardView(summary: gameOver)
        XCTAssertEqual(gameOverCard.outcomeBadgeText, "Game Over")
        XCTAssertEqual(gameOverCard.cardBorderColor, Color.red.opacity(0.25))
        XCTAssertEqual(gameOverCard.cardBorderWidth, 1.0)

        let inProgress = GameResultSummary(
            outcome: .inProgress,
            score: 400,
            bestScore: 5000,
            highestTile: 64,
            boardSizeLabel: "4×4",
            bestCombo: 1,
            totalMoves: 20,
            totalMerges: 12
        )
        let inProgressCard = GameResultSummaryCardView(summary: inProgress)
        XCTAssertEqual(inProgressCard.outcomeBadgeText, "In Progress")
        XCTAssertEqual(inProgressCard.cardBorderColor, Color.blue.opacity(0.25))
        XCTAssertEqual(inProgressCard.cardBorderWidth, 1.0)
    }

    func testStatusBannerVisualChipColorsMatchKind() {
        let saveErrorBanner = GameStatusBannerView(
            banner: GameStatusBanner(kind: .saveError, message: "Disk full"),
            onDismiss: {}
        )
        XCTAssertEqual(saveErrorBanner.iconChipBackgroundColor, Color.red.opacity(0.14))
        XCTAssertEqual(saveErrorBanner.dismissButtonBackgroundColor, Color.red.opacity(0.14))

        let restoreBanner = GameStatusBannerView(
            banner: GameStatusBanner(kind: .restoreFallback, message: "Restored backup"),
            onDismiss: {}
        )
        XCTAssertEqual(restoreBanner.iconChipBackgroundColor, Color.orange.opacity(0.14))
        XCTAssertEqual(restoreBanner.dismissButtonBackgroundColor, Color.orange.opacity(0.14))

        let dailyBanner = GameStatusBannerView(
            banner: GameStatusBanner(kind: .dailyChallenge(dateIdentifier: "2026-12-25"), message: "New puzzle ready"),
            onDismiss: {}
        )
        XCTAssertEqual(dailyBanner.iconChipBackgroundColor, Color.blue.opacity(0.14))
        XCTAssertEqual(dailyBanner.dismissButtonBackgroundColor, Color.blue.opacity(0.14))
    }
}
#endif
