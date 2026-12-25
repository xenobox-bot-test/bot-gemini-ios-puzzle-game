import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class GameResultSummaryAccessibilityTests: XCTestCase {
    func testGameResultSummaryCardVisualStatesAndHints() {
        let victory = GameResultSummary(
            outcome: .won,
            score: 2048,
            bestScore: 4096,
            highestTile: 2048,
            boardSizeLabel: "4x4",
            bestCombo: 3,
            totalMoves: 80,
            totalMerges: 40
        )
        let victoryCard = GameResultSummaryCardView(
            summary: victory,
            onContinueEndless: {},
            onShare: {}
        )
        XCTAssertEqual(victoryCard.visualState, .victory)
        XCTAssertEqual(victoryCard.accessibilityHint, "Use Continue Playing for endless mode or Share Result to copy your summary")

        let newBest = GameResultSummary(
            outcome: .won,
            score: 5000,
            bestScore: 5000,
            highestTile: 2048,
            boardSizeLabel: "4x4",
            bestCombo: 4,
            totalMoves: 100,
            totalMerges: 50
        )
        let newBestCard = GameResultSummaryCardView(summary: newBest)
        XCTAssertEqual(newBestCard.visualState, .newBest)
        XCTAssertEqual(newBestCard.accessibilityHint, "New best score achieved")

        let gameOver = GameResultSummary(
            outcome: .gameOver,
            score: 300,
            bestScore: 5000,
            highestTile: 128,
            boardSizeLabel: "4x4",
            bestCombo: 1,
            totalMoves: 20,
            totalMerges: 10
        )
        let gameOverCard = GameResultSummaryCardView(summary: gameOver, onShare: {})
        XCTAssertEqual(gameOverCard.visualState, .gameOver)
        XCTAssertEqual(gameOverCard.accessibilityHint, "Use Share Result to copy your game summary")

        let inProgress = GameResultSummary(
            outcome: .inProgress,
            score: 120,
            bestScore: 5000,
            highestTile: 64,
            boardSizeLabel: "4x4",
            bestCombo: 2,
            totalMoves: 10,
            totalMerges: 5
        )
        let inProgressCard = GameResultSummaryCardView(summary: inProgress)
        XCTAssertEqual(inProgressCard.visualState, .inProgress)
        XCTAssertEqual(inProgressCard.accessibilityHint, "Game currently in progress")
    }
}
#endif
