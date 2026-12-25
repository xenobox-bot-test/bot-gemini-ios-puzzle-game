import XCTest
@testable import PuzzleGameCore

final class PuzzleHeaderBestProgressTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBestScoreProgressHidesWhenBestScoreIsNonPositive() {
        let zeroHeader = PuzzleHeaderView(
            currentScore: 128,
            bestScore: 0,
            canUndo: false,
            selectedSize: .fourByFour,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertFalse(zeroHeader.shouldShowBestProgress)
        XCTAssertEqual(zeroHeader.bestScoreProgress, 0)
        XCTAssertEqual(zeroHeader.pointsRemainingToBest, 0)
        XCTAssertEqual(zeroHeader.bestScoreProgressLabel, "")
        XCTAssertEqual(zeroHeader.bestScoreProgressAccessibilityValue, "")

        let negativeHeader = PuzzleHeaderView(
            currentScore: -10,
            bestScore: -5,
            canUndo: false,
            selectedSize: .fourByFour,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertFalse(negativeHeader.shouldShowBestProgress)
        XCTAssertEqual(negativeHeader.bestScoreProgress, 0)
        XCTAssertEqual(negativeHeader.bestScoreProgressLabel, "")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testBestScoreProgressTracksRemainingAndNewBestState() {
        let inProgress = PuzzleHeaderView(
            currentScore: 750,
            bestScore: 2000,
            canUndo: true,
            selectedSize: .fourByFour,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertTrue(inProgress.shouldShowBestProgress)
        XCTAssertEqual(inProgress.bestScoreProgress, 0.375, accuracy: 0.0001)
        XCTAssertEqual(inProgress.pointsRemainingToBest, 1250)
        XCTAssertEqual(inProgress.bestScoreProgressLabel, "1,250 to best")
        XCTAssertEqual(inProgress.bestScoreProgressAccessibilityValue, "38% of best score")

        let newBest = PuzzleHeaderView(
            currentScore: 2500,
            bestScore: 2000,
            canUndo: true,
            selectedSize: .fourByFour,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertTrue(newBest.isNewBestScore)
        XCTAssertEqual(newBest.bestScoreProgress, 1.0)
        XCTAssertEqual(newBest.pointsRemainingToBest, 0)
        XCTAssertEqual(newBest.bestScoreProgressLabel, "New Best!")
        XCTAssertEqual(newBest.bestScoreProgressAccessibilityValue, "New Best, 100%")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testScoreBadgeBorderWidthReflectsHighlightState() {
        let normal = ScoreBadgeView(title: "SCORE", value: 1200, isHighlighted: false)
        let highlighted = ScoreBadgeView(title: "BEST", value: 1200, isHighlighted: true)

        XCTAssertEqual(normal.borderWidth, 0)
        XCTAssertEqual(highlighted.borderWidth, 1.5)
        XCTAssertEqual(highlighted.displayValue, "1,200")
    }
    #endif
}
