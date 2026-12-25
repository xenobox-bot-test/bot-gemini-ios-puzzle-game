import XCTest
@testable import PuzzleGameCore

final class PuzzleHeaderAccessibilityTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testScoreBadgeViewAccessibilityLabel() {
        let scoreBadge = ScoreBadgeView(title: "SCORE", value: 2048)
        let bestBadge = ScoreBadgeView(title: "BEST", value: 4096)

        XCTAssertEqual(scoreBadge.accessibilityLabel, "SCORE: 2048")
        XCTAssertEqual(bestBadge.accessibilityLabel, "BEST: 4096")
        _ = scoreBadge.body
        _ = bestBadge.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testHeaderViewAccessibilityLabelsReflectUndoAndScores() {
        let disabledUndo = PuzzleHeaderView(
            currentScore: 128,
            bestScore: 512,
            canUndo: false,
            selectedSize: .fourByFour,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(disabledUndo.undoButtonAccessibilityLabel, "Undo unavailable")
        XCTAssertEqual(disabledUndo.resetButtonAccessibilityLabel, "Start new game")
        XCTAssertEqual(disabledUndo.sizePickerAccessibilityLabel, "Board size: \(BoardSizeOption.fourByFour.label)")
        XCTAssertEqual(
            disabledUndo.headerAccessibilitySummary,
            "Score: 128, Best: 512, Board size: \(BoardSizeOption.fourByFour.label)"
        )
        _ = disabledUndo.body

        let enabledUndo = PuzzleHeaderView(
            currentScore: 256,
            bestScore: 512,
            canUndo: true,
            selectedSize: .fiveByFive,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(enabledUndo.undoButtonAccessibilityLabel, "Undo last move")
        XCTAssertEqual(enabledUndo.sizePickerAccessibilityLabel, "Board size: \(BoardSizeOption.fiveByFive.label)")
        XCTAssertEqual(
            enabledUndo.headerAccessibilitySummary,
            "Score: 256, Best: 512, Board size: \(BoardSizeOption.fiveByFive.label)"
        )
        _ = enabledUndo.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testHeaderViewAccessibilityLabelsCoverAllBoardSizes() {
        for option in BoardSizeOption.allCases {
            let header = PuzzleHeaderView(
                currentScore: 0,
                bestScore: 0,
                canUndo: false,
                selectedSize: option,
                onUndo: {},
                onReset: {},
                onSelectSize: { _ in }
            )
            XCTAssertEqual(header.sizePickerAccessibilityLabel, "Board size: \(option.label)")
            XCTAssertEqual(header.headerAccessibilitySummary, "Score: 0, Best: 0, Board size: \(option.label)")
            _ = header.body
        }
    }

    func testScoreBadgeFormatsGroupedValuesAndClampsNegatives() {
        XCTAssertEqual(ScoreBadgeView(title: "SCORE", value: -50).displayValue, "0")
        XCTAssertEqual(ScoreBadgeView(title: "SCORE", value: 999).displayValue, "999")
        XCTAssertEqual(ScoreBadgeView(title: "SCORE", value: 2048).displayValue, "2,048")
        XCTAssertEqual(ScoreBadgeView(title: "BEST", value: 1_048_576, isHighlighted: true).displayValue, "1,048,576")
    }

    func testHeaderFlagsNewBestScoreOnlyWhenPositiveAndMatchingBest() {
        let emptyHeader = PuzzleHeaderView(
            currentScore: 0,
            bestScore: 0,
            canUndo: false,
            selectedSize: .fourByFour,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertFalse(emptyHeader.isNewBestScore)

        let trailingHeader = PuzzleHeaderView(
            currentScore: 1024,
            bestScore: 2048,
            canUndo: true,
            selectedSize: .fourByFour,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertFalse(trailingHeader.isNewBestScore)

        let recordHeader = PuzzleHeaderView(
            currentScore: 2048,
            bestScore: 2048,
            canUndo: true,
            selectedSize: .fourByFour,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertTrue(recordHeader.isNewBestScore)
    }
    #endif
}
