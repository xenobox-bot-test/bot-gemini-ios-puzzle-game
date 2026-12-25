import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewStatusBarLayoutTests: XCTestCase {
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

    func testStatusBarLayoutModeBreakpoints() {
        let view = makeView(board: GameBoard(cells: [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]))

        XCTAssertEqual(view.statusBarLayoutMode(forWidth: -10), .compactTwoRow)
        XCTAssertEqual(view.statusBarLayoutMode(forWidth: 320), .compactTwoRow)
        XCTAssertEqual(view.statusBarLayoutMode(forWidth: 375), .compactTwoRow)
        XCTAssertEqual(view.statusBarLayoutMode(forWidth: 419), .compactTwoRow)
        XCTAssertEqual(view.statusBarLayoutMode(forWidth: 420), .regularSingleRow)
        XCTAssertEqual(view.statusBarLayoutMode(forWidth: 500), .regularSingleRow)
    }

    func testStatusBarColorsAndLabelsAcrossDangerStates() {
        let safeView = makeView(board: GameBoard(cells: [
            [2, 2, 0, 0],
            [4, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]))
        XCTAssertEqual(safeView.boardDangerLevel, .safe)
        XCTAssertEqual(safeView.mergePairsBadgeColor, .green)
        XCTAssertEqual(safeView.statusAnnouncementColor, .secondary)
        XCTAssertEqual(safeView.mergePairsBadgeAccessibilityLabel, "1 merge, board status safe, next milestone 2048")

        let cautionView = makeView(board: GameBoard(cells: [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [512, 1024, 2, 4],
            [8, 16, 0, 0]
        ]))
        XCTAssertEqual(cautionView.boardDangerLevel, .caution)
        XCTAssertEqual(cautionView.mergePairsBadgeColor, .orange)
        XCTAssertEqual(cautionView.statusAnnouncementColor, .orange)
        XCTAssertEqual(cautionView.mergePairsBadgeAccessibilityLabel, "No merges, board status low space, next milestone 2048")

        let criticalView = makeView(board: GameBoard(cells: [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [512, 1024, 2, 4],
            [8, 16, 32, 64]
        ]))
        XCTAssertEqual(criticalView.boardDangerLevel, .critical)
        XCTAssertEqual(criticalView.mergePairsBadgeColor, .red)
        XCTAssertEqual(criticalView.mergePairsBadgeAccessibilityLabel, "No merges, board status critical, next milestone 2048")
    }

    func testEndlessNextTargetBadgeTextUpdatesBeyond2048() {
        let endlessView = makeView(board: GameBoard(
            cells: [
                [2048, 2048, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 20000,
            isEndlessMode: true
        ))
        XCTAssertEqual(endlessView.nextTargetTile, 4096)
        XCTAssertEqual(endlessView.nextTargetBadgeText, "Next 4096")
    }
}
#endif
