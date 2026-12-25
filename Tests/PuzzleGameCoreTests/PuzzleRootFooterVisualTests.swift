import XCTest
@testable import PuzzleGameCore

final class PuzzleRootFooterVisualTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testFooterBadgesReflectEmptySpaceAndHintScore() {
        let boardWithMerge = GameBoard(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        let state = PuzzleRootState(
            currentScore: 0,
            bestScore: 100,
            canUndo: false,
            selectedSize: .fourByFour,
            board: boardWithMerge,
            overlayState: .hidden,
            statusAnnouncement: "Playing",
            headerAccessibilityLabel: "Header",
            boardAccessibilityLabel: "Board"
        )
        let view = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            onHint: {}
        )

        XCTAssertFalse(view.isBoardSpaceLow)
        XCTAssertEqual(view.emptyCellsBadgeText, "14 empty")
        XCTAssertEqual(view.statusSystemImage, "info.circle")
        XCTAssertEqual(view.hintButtonTitle, "Hint (+4)")

        let fullLostBoard = GameBoard(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ])
        let lostState = PuzzleRootState(
            currentScore: 48,
            bestScore: 100,
            canUndo: true,
            selectedSize: .fourByFour,
            board: fullLostBoard,
            overlayState: .gameOver(finalScore: 48),
            statusAnnouncement: "Game Over",
            headerAccessibilityLabel: "Header",
            boardAccessibilityLabel: "Board"
        )
        let lostView = PuzzleRootView(
            state: lostState,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            onHint: {}
        )

        XCTAssertTrue(lostView.isBoardSpaceLow)
        XCTAssertEqual(lostView.emptyCellsBadgeText, "Board full")
        XCTAssertEqual(lostView.statusSystemImage, "xmark.octagon.fill")
        XCTAssertEqual(lostView.hintButtonTitle, "Hint")
    }
    #endif
}
