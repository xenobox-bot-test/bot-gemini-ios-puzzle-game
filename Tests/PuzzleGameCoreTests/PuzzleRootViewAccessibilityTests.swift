import XCTest
@testable import PuzzleGameCore

final class PuzzleRootViewAccessibilityTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testRootViewAccessibilityLabelsForPlayingBoard() {
        let board = GameBoard(
            cells: [
                [2, 4, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 16
        )
        let session = GameSession(board: board, bestScore: 64)
        let state = PuzzleRootState.from(session: session)
        let view = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )

        XCTAssertEqual(view.statusAnnouncementAccessibilityLabel, state.statusAnnouncement)
        XCTAssertEqual(
            view.rootAccessibilitySummary,
            "\(state.headerAccessibilityLabel), \(state.boardAccessibilityLabel), \(state.statusAnnouncement)"
        )
        _ = view.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testRootViewAccessibilitySummaryForWonAndGameOverStates() {
        let wonBoard = GameBoard(
            cells: [
                [2048, 0, 0, 0],
                [0, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 4096
        )
        let wonState = PuzzleRootState.from(session: GameSession(board: wonBoard, bestScore: 4096))
        let wonView = PuzzleRootView(
            state: wonState,
            palette: .forTheme(.dark),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(wonView.statusAnnouncementAccessibilityLabel, "You won with score 4096")
        XCTAssertTrue(wonView.rootAccessibilitySummary.contains("You won with score 4096"))
        _ = wonView.body

        let lostBoard = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 320
        )
        let lostState = PuzzleRootState.from(session: GameSession(board: lostBoard, bestScore: 1024))
        let lostView = PuzzleRootView(
            state: lostState,
            palette: .forTheme(.highContrast),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(lostView.statusAnnouncementAccessibilityLabel, "Game over with score 320")
        XCTAssertTrue(lostView.rootAccessibilitySummary.contains("Game over with score 320"))
        _ = lostView.body
    }
    #endif
}
