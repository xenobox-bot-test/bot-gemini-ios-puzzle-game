import XCTest
@testable import PuzzleGameCore

final class GameResultSummaryTests: XCTestCase {
    func testClassicVictoryShareTextIncludesComboAndNewBest() {
        let board = GameBoard(cells: [
            [2048, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 2048)
        let session = GameSession(board: board, bestScore: 2048)
        let combo = MergeComboSnapshot(
            currentCombo: 3,
            bestCombo: 5,
            totalMoves: 84,
            totalMerges: 41,
            lastScoreGained: 2048
        )
        let state = PuzzleRootState.from(session: session, comboSnapshot: combo)
        let summary = GameResultSummary.from(state: state)

        XCTAssertEqual(summary.outcome, .won)
        XCTAssertEqual(summary.title, "You Won!")
        XCTAssertTrue(summary.isNewBestScore)
        XCTAssertEqual(summary.headlineStatsText, "Score 2048 · Best 2048 · Max Tile 2048")
        XCTAssertEqual(summary.comboStatsText, "Best Combo 5x · 84 moves · 41 merges")
        XCTAssertTrue(summary.shareText.contains("Puzzle Game · 4x4"))
        XCTAssertTrue(summary.shareText.contains("Result: Victory"))
        XCTAssertTrue(summary.shareText.contains("Best Combo: 5x"))
        XCTAssertTrue(summary.shareText.contains("New Best Score!"))
    }

    func testDailyGameOverIncludesDateIdentifierAndOmitsNewBestWhenLower() {
        let board = GameBoard(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 512)
        let session = GameSession(board: board, bestScore: 1024)
        let combo = MergeComboSnapshot(
            currentCombo: 0,
            bestCombo: 2,
            totalMoves: 30,
            totalMerges: 12,
            lastScoreGained: 0
        )
        let state = PuzzleRootState.from(session: session, comboSnapshot: combo)
        let summary = GameResultSummary.from(state: state, dailyDateIdentifier: "2026-12-25")

        XCTAssertEqual(summary.outcome, .gameOver)
        XCTAssertEqual(summary.title, "Daily Over")
        XCTAssertFalse(summary.isNewBestScore)
        XCTAssertTrue(summary.shareText.contains("Puzzle Game Daily (2026-12-25) · 4x4"))
        XCTAssertTrue(summary.shareText.contains("Result: Game Over"))
        XCTAssertFalse(summary.shareText.contains("New Best Score!"))
        XCTAssertTrue(summary.accessibilitySummary.contains("Daily 2026-12-25"))
    }

    func testInitializerClampsNegativeValuesAndNormalizesEmptyDailyDate() {
        let summary = GameResultSummary(
            outcome: .inProgress,
            score: -10,
            bestScore: -20,
            highestTile: -4,
            boardSizeLabel: "5x5",
            bestCombo: -3,
            totalMoves: -2,
            totalMerges: -1,
            dailyDateIdentifier: ""
        )

        XCTAssertEqual(summary.score, 0)
        XCTAssertEqual(summary.bestScore, 0)
        XCTAssertEqual(summary.highestTile, 0)
        XCTAssertEqual(summary.bestCombo, 0)
        XCTAssertEqual(summary.totalMoves, 0)
        XCTAssertEqual(summary.totalMerges, 0)
        XCTAssertNil(summary.dailyDateIdentifier)
        XCTAssertFalse(summary.isNewBestScore)
        XCTAssertEqual(summary.title, "In Progress")
    }

    func testCodableRoundTripPreservesSummaryFields() throws {
        let original = GameResultSummary(
            outcome: .won,
            score: 4096,
            bestScore: 4096,
            highestTile: 2048,
            boardSizeLabel: "4x4",
            bestCombo: 6,
            totalMoves: 120,
            totalMerges: 60,
            dailyDateIdentifier: "2026-12-25"
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(GameResultSummary.self, from: data)
        XCTAssertEqual(decoded, original)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testResultSummaryCardViewInitializesAndInvokesShareCallback() {
        var didShare = false
        let summary = GameResultSummary(
            outcome: .won,
            score: 2048,
            bestScore: 2048,
            highestTile: 2048,
            boardSizeLabel: "4x4",
            bestCombo: 4,
            totalMoves: 70,
            totalMerges: 35
        )
        let view = GameResultSummaryCardView(summary: summary, onShare: {
            didShare = true
        })
        view.onShare?()
        XCTAssertTrue(didShare)
        XCTAssertEqual(view.summary.title, "You Won!")
    }
    #endif

    func testEfficiencyMetricsHandleZeroMovesAndActiveGames() {
        let zeroMoves = GameResultSummary(
            outcome: .inProgress,
            score: 0,
            bestScore: 0,
            highestTile: 2,
            boardSizeLabel: "4x4",
            bestCombo: 0,
            totalMoves: 0,
            totalMerges: 0
        )
        XCTAssertEqual(zeroMoves.mergeRatePercentage, 0)
        XCTAssertEqual(zeroMoves.averageScorePerMove, 0)
        XCTAssertNil(zeroMoves.efficiencyStatsText)
        XCTAssertFalse(zeroMoves.shareText.contains("Merge Rate"))

        let played = GameResultSummary(
            outcome: .won,
            score: 2048,
            bestScore: 2048,
            highestTile: 2048,
            boardSizeLabel: "4x4",
            bestCombo: 5,
            totalMoves: 80,
            totalMerges: 40
        )
        XCTAssertEqual(played.mergeRatePercentage, 50)
        XCTAssertEqual(played.averageScorePerMove, 26)
        XCTAssertEqual(played.efficiencyStatsText, "Merge Rate 50% · 26 pts/move")
        XCTAssertTrue(played.shareText.contains("Merge Rate 50% · 26 pts/move"))

        let capped = GameResultSummary(
            outcome: .won,
            score: 1000,
            bestScore: 1000,
            highestTile: 512,
            boardSizeLabel: "4x4",
            bestCombo: 4,
            totalMoves: 10,
            totalMerges: 15
        )
        XCTAssertEqual(capped.mergeRatePercentage, 100)
    }

    func testAccessibilitySummaryIncludesEfficiencyMetricsWhenMovesExist() {
        let zeroMoves = GameResultSummary(
            outcome: .inProgress,
            score: 0,
            bestScore: 0,
            highestTile: 2,
            boardSizeLabel: "4x4",
            bestCombo: 0,
            totalMoves: 0,
            totalMerges: 0
        )
        XCTAssertFalse(zeroMoves.accessibilitySummary.contains("merge rate"))
        XCTAssertFalse(zeroMoves.accessibilitySummary.contains("per move"))

        let singular = GameResultSummary(
            outcome: .inProgress,
            score: 2,
            bestScore: 2,
            highestTile: 4,
            boardSizeLabel: "4x4",
            bestCombo: 1,
            totalMoves: 2,
            totalMerges: 1
        )
        XCTAssertTrue(singular.accessibilitySummary.contains("merge rate 50%"))
        XCTAssertTrue(singular.accessibilitySummary.contains("1 point per move"))

        let plural = GameResultSummary(
            outcome: .won,
            score: 2048,
            bestScore: 2048,
            highestTile: 2048,
            boardSizeLabel: "4x4",
            bestCombo: 5,
            totalMoves: 80,
            totalMerges: 40
        )
        XCTAssertTrue(plural.accessibilitySummary.contains("merge rate 50%"))
        XCTAssertTrue(plural.accessibilitySummary.contains("26 points per move"))
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testResultSummaryCardOutcomeIconsAndMergeRateProgress() {
        let won = GameResultSummary(
            outcome: .won,
            score: 4096,
            bestScore: 4096,
            highestTile: 2048,
            boardSizeLabel: "4x4",
            bestCombo: 4,
            totalMoves: 40,
            totalMerges: 20
        )
        let wonCard = GameResultSummaryCardView(summary: won)
        XCTAssertEqual(wonCard.outcomeSystemImage, "trophy.fill")
        XCTAssertEqual(wonCard.mergeRateProgress, 0.5, accuracy: 0.0001)

        let lost = GameResultSummary(
            outcome: .gameOver,
            score: 512,
            bestScore: 1024,
            highestTile: 128,
            boardSizeLabel: "4x4",
            bestCombo: 2,
            totalMoves: 0,
            totalMerges: 0
        )
        let lostCard = GameResultSummaryCardView(summary: lost)
        XCTAssertEqual(lostCard.outcomeSystemImage, "flag.checkered")
        XCTAssertEqual(lostCard.mergeRateProgress, 0.0, accuracy: 0.0001)

        let active = GameResultSummary(
            outcome: .inProgress,
            score: 64,
            bestScore: 1024,
            highestTile: 32,
            boardSizeLabel: "5x5",
            bestCombo: 1,
            totalMoves: 10,
            totalMerges: 10
        )
        let activeCard = GameResultSummaryCardView(summary: active)
        XCTAssertEqual(activeCard.outcomeSystemImage, "play.circle.fill")
        XCTAssertEqual(activeCard.mergeRateProgress, 1.0, accuracy: 0.0001)
        _ = wonCard.body
        _ = lostCard.body
        _ = activeCard.body
    }
    #endif
}
