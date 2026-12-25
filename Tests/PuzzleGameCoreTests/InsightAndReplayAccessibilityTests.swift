import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class InsightAndReplayAccessibilityTests: XCTestCase {
    func testGameOverInsightCardAccessibilityStates() {
        let emptyCard = GameOverInsightSummaryCardView(snapshot: GameOverInsightSnapshot())
        XCTAssertNil(emptyCard.goalProgressText)
        XCTAssertEqual(emptyCard.accessibilitySummary, "No game insights yet")
        XCTAssertEqual(emptyCard.accessibilityHint, "Finish a game to record insights")

        let firstEntry = GameOverInsightEntry(
            score: 900,
            highestTile: 512,
            totalMerges: 30,
            scoreDeltaFromPrevious: 900
        )
        let firstRunCard = GameOverInsightSummaryCardView(
            snapshot: GameOverInsightSnapshot(entries: [firstEntry])
        )
        XCTAssertFalse(firstRunCard.hasPreviousRecord)
        XCTAssertEqual(firstRunCard.headlineText, "Max 512 · First run")
        XCTAssertEqual(firstRunCard.accessibilitySummary, "Max 512, First run, 25% of 2048 goal")

        let latestEntry = GameOverInsightEntry(
            score: 1200,
            highestTile: 1024,
            totalMerges: 40,
            scoreDeltaFromPrevious: 300
        )
        let populatedCard = GameOverInsightSummaryCardView(
            snapshot: GameOverInsightSnapshot(entries: [latestEntry, firstEntry])
        )
        XCTAssertTrue(populatedCard.hasPreviousRecord)
        XCTAssertEqual(populatedCard.goalProgressText, "Goal 50%")
        XCTAssertEqual(populatedCard.accessibilitySummary, "Max 1024, +300 vs prev, 50% of 2048 goal")
        XCTAssertEqual(populatedCard.accessibilityHint, "Shows your latest score delta and progress toward 2048")

        let errorCard = GameOverInsightSummaryCardView(
            snapshot: GameOverInsightSnapshot(),
            error: .corruptedData
        )
        XCTAssertEqual(errorCard.accessibilitySummary, "Game over insights could not be loaded")
        XCTAssertEqual(errorCard.accessibilityHint, "Clear to reset game over insight history")
    }

    func testMoveReplayTimelineCardAccessibilityStates() {
        let emptyCard = MoveReplayTimelineCardView(snapshot: MoveReplayTimelineSnapshot())
        XCTAssertEqual(emptyCard.playbackStatusText, "Empty")
        XCTAssertEqual(emptyCard.accessibilitySummary, "Replay: 0 steps, Empty")
        XCTAssertEqual(emptyCard.accessibilityHint, "Make a move to record replay history")

        let step = MoveReplayStep(
            id: 1,
            direction: .left,
            scoreAfter: 16,
            scoreDelta: 8,
            highestTile: 8,
            cells: [[8, 0], [0, 0]]
        )
        let pausedCard = MoveReplayTimelineCardView(
            snapshot: MoveReplayTimelineSnapshot(steps: [step], currentIndex: 0, isPlaying: false)
        )
        XCTAssertEqual(pausedCard.playbackStatusText, "Paused")
        XCTAssertEqual(pausedCard.accessibilitySummary, "Replay: 1/1, Paused, Score 16, Max 8")
        XCTAssertEqual(pausedCard.accessibilityHint, "Use Play, Prev, or Next to inspect recorded moves")

        let playingCard = MoveReplayTimelineCardView(
            snapshot: MoveReplayTimelineSnapshot(steps: [step], currentIndex: 0, isPlaying: true)
        )
        XCTAssertEqual(playingCard.playbackStatusText, "Playing")
        XCTAssertEqual(playingCard.accessibilitySummary, "Replay: 1/1, Playing, Score 16, Max 8")
        XCTAssertEqual(playingCard.accessibilityHint, "Use Pause or step controls to inspect moves")

        let fullCard = MoveReplayTimelineCardView(
            snapshot: MoveReplayTimelineSnapshot(steps: [step], maxSteps: 1, currentIndex: 0, isPlaying: false)
        )
        XCTAssertTrue(fullCard.isAtCapacity)
        XCTAssertEqual(fullCard.visualState, .warning)
        XCTAssertEqual(fullCard.accessibilitySummary, "Replay: 1/1, Paused, Score 16, Max 8, history limit reached")
        XCTAssertEqual(fullCard.accessibilityHint, "Oldest replay steps will be replaced or Clear to reset")

        let errorCard = MoveReplayTimelineCardView(
            snapshot: MoveReplayTimelineSnapshot(steps: [step]),
            error: .corruptedData
        )
        XCTAssertEqual(errorCard.visualState, .error)
        XCTAssertEqual(errorCard.progressLabel, "Replay: Error")
        XCTAssertEqual(errorCard.playbackStatusText, "Error")
        XCTAssertEqual(errorCard.errorDetailText, "Replay timeline could not be loaded.")
        XCTAssertEqual(errorCard.accessibilitySummary, "Replay: Error, Replay timeline could not be loaded.")
        XCTAssertEqual(errorCard.accessibilityHint, "Clear to reset replay timeline")

        let saveErrorCard = MoveReplayTimelineCardView(
            snapshot: MoveReplayTimelineSnapshot(steps: [step]),
            error: .saveFailed
        )
        XCTAssertEqual(saveErrorCard.visualState, .error)
        XCTAssertEqual(saveErrorCard.errorDetailText, "Replay timeline changes could not be saved.")
    }

    func testContrastBadgeVisualStateTransitions() {
        let pref = TileLabelContrastPreference(standard: .aa, autoBoostLowContrast: true)
        let normal = TileLabelContrastBadgeView(preference: pref, measuredMinRatio: 7.2)
        XCTAssertEqual(normal.visualState, .normal)
        XCTAssertFalse(normal.badgeText.contains("Low contrast"))

        let warning = TileLabelContrastBadgeView(
            preference: pref,
            measuredMinRatio: 3.1,
            isBelowThreshold: true,
            failingTileValues: [2, 8]
        )
        XCTAssertEqual(warning.visualState, .warning)
        XCTAssertTrue(warning.badgeText.contains("Low contrast"))
        XCTAssertTrue(warning.accessibilityHint.contains("2, 8"))

        let errorOverWarning = TileLabelContrastBadgeView(
            preference: pref,
            error: .corruptedData,
            measuredMinRatio: 3.1,
            isBelowThreshold: true,
            failingTileValues: [2, 8]
        )
        XCTAssertEqual(errorOverWarning.visualState, .error)
        XCTAssertEqual(errorOverWarning.badgeText, "Contrast Error")
        XCTAssertEqual(errorOverWarning.accessibilityHint, "Tile label contrast preference could not be loaded")
    }
}
#endif
