import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewStatusBarProgressTests: XCTestCase {
    private func makeView(board: GameBoard, bestScore: Int = 0) -> PuzzleRootView {
        let state = PuzzleRootState(
            currentScore: board.score,
            bestScore: bestScore,
            canUndo: false,
            selectedSize: .fourByFour,
            board: board,
            overlayState: .hidden,
            statusAnnouncement: "Game in progress",
            headerAccessibilityLabel: "Header",
            boardAccessibilityLabel: "Board"
        )
        return PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            onHint: {}
        )
    }

    func testNextTargetProgressBeforeAndAfter2048() {
        let midGame = makeView(board: GameBoard(cells: [
            [512, 256, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]))
        XCTAssertEqual(midGame.nextTargetTile, 2048)
        XCTAssertEqual(midGame.nextTargetProgressRatio, 0.25, accuracy: 0.0001)
        XCTAssertEqual(midGame.nextTargetProgressPercentage, 25)
        XCTAssertEqual(midGame.nextTargetProgressAccentColor, .blue)
        XCTAssertEqual(midGame.nextTargetProgressAccessibilityLabel, "Progress toward 2048 tile, 25 percent")

        let endless = makeView(board: GameBoard(
            cells: [
                [2048, 1024, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 20000,
            isEndlessMode: true
        ))
        XCTAssertEqual(endless.nextTargetTile, 4096)
        XCTAssertEqual(endless.nextTargetProgressRatio, 0.5, accuracy: 0.0001)
        XCTAssertEqual(endless.nextTargetProgressPercentage, 50)
        XCTAssertEqual(endless.nextTargetProgressAccentColor, .green)
        XCTAssertEqual(endless.nextTargetProgressAccessibilityLabel, "Progress toward 4096 tile, 50 percent")
    }

    func testEmptyBoardTargetProgressIsZero() {
        let empty = makeView(board: GameBoard(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]))
        XCTAssertEqual(empty.nextTargetProgressRatio, 0.0, accuracy: 0.0001)
        XCTAssertEqual(empty.nextTargetProgressPercentage, 0)
        XCTAssertEqual(empty.nextTargetProgressAccentColor, .blue)
        XCTAssertEqual(empty.nextTargetProgressAccessibilityLabel, "Progress toward 2048 tile, 0 percent")
    }
}
#endif
