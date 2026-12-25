import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class RootViewErrorCardVisibilityTests: XCTestCase {
    func testRootViewShowsRecoveryCardsWhenOnlyErrorsExist() {
        let board = GameBoard(size: 4)
        let state = PuzzleRootState.from(session: GameSession(board: board))
        let rootView = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            boardSnapshotGalleryError: .corruptedData,
            tileLabelContrastError: .corruptedData,
            dailyStreakShieldError: .corruptedData,
            moveReplayTimelineError: .corruptedData,
            gameOverInsightError: .corruptedData,
            swipeSensitivityError: .corruptedData
        )

        XCTAssertTrue(rootView.shouldShowBoardSnapshotGalleryCard)
        XCTAssertTrue(rootView.shouldShowTileLabelContrastBadge)
        XCTAssertTrue(rootView.shouldShowDailyStreakShieldCard)
        XCTAssertTrue(rootView.shouldShowMoveReplayTimelineCard)
        XCTAssertTrue(rootView.shouldShowGameOverInsightCard)
        XCTAssertTrue(rootView.shouldShowSwipeSensitivityCard)
    }

    func testShieldWarningErrorsDoNotEscalateToFatalErrorState() {
        let snapshot = DailyStreakShieldSnapshot(availableShields: 2, maxShields: 3)
        XCTAssertEqual(DailyStreakShieldCardView(snapshot: snapshot, error: .inventoryFull).visualState, .warning)
        XCTAssertEqual(DailyStreakShieldCardView(snapshot: snapshot, error: .alreadyProtectedToday).visualState, .warning)
        XCTAssertEqual(DailyStreakShieldCardView(snapshot: snapshot, error: .noShieldsAvailable).visualState, .warning)
        XCTAssertEqual(DailyStreakShieldCardView(snapshot: snapshot, error: .corruptedData).visualState, .error)
        XCTAssertEqual(DailyStreakShieldCardView(snapshot: snapshot, error: .saveFailed).visualState, .error)
    }

    func testGameOverInsightCardVisualStatesAndErrorMessages() {
        let empty = GameOverInsightSummaryCardView(snapshot: GameOverInsightSnapshot())
        XCTAssertEqual(empty.visualState, .warning)
        XCTAssertNil(empty.errorDetailText)

        let entry = GameOverInsightEntry(score: 500, highestTile: 256, totalMerges: 18, scoreDeltaFromPrevious: 500)
        let normal = GameOverInsightSummaryCardView(snapshot: GameOverInsightSnapshot(entries: [entry]))
        XCTAssertEqual(normal.visualState, .normal)

        let corrupted = GameOverInsightSummaryCardView(snapshot: GameOverInsightSnapshot(), error: .corruptedData)
        XCTAssertEqual(corrupted.visualState, .error)
        XCTAssertEqual(corrupted.errorDetailText, "Insight history could not be loaded.")
        XCTAssertEqual(corrupted.accessibilitySummary, "Game over insights could not be loaded")

        let saveFailed = GameOverInsightSummaryCardView(snapshot: GameOverInsightSnapshot(), error: .saveFailed)
        XCTAssertEqual(saveFailed.visualState, .error)
        XCTAssertEqual(saveFailed.errorDetailText, "Insight history changes could not be saved.")
        XCTAssertEqual(saveFailed.accessibilitySummary, "Game over insight changes could not be saved")
    }
}
#endif
