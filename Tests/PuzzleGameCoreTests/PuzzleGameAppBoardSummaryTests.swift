import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppBoardSummaryTests: XCTestCase {
    func testAppBoardSummaryMatchesSceneAndAssembly() {
        let assembly = PuzzleGameAppAssembly(
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 16)
        )
        let fixedDate = Date(timeIntervalSince1970: 1_766_438_400)
        let app = PuzzleGameApp(assembly: assembly, dailyReferenceDate: fixedDate)
        let scene = app.makeScene()

        XCTAssertEqual(app.currentBoardSummary, scene.currentBoardSummary)
        XCTAssertEqual(app.currentBoardSummary, assembly.gameViewModel.currentBoardSummary)
        XCTAssertEqual(app.boardSummaryAccessibilityLabel, scene.boardSummaryAccessibilityLabel)
    }

    func testAppBoardSummaryTracksMoveUndoAndBoardSizeChange() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: 0))

        let assembly = PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 28)
        )
        let app = PuzzleGameApp(assembly: assembly)
        let initialLabel = app.boardSummaryAccessibilityLabel

        assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(app.currentBoardSummary.score, 4)
        XCTAssertTrue(app.boardSummaryAccessibilityLabel.contains("score 4"))

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(app.boardSummaryAccessibilityLabel, initialLabel)

        assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(app.currentBoardSummary.size, 5)
        XCTAssertTrue(app.boardSummaryAccessibilityLabel.hasPrefix("5 by 5 board,"))
    }
}
#endif
