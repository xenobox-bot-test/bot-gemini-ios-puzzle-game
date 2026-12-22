import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppSceneBoardSummaryTests: XCTestCase {
    func testAppSceneBoardSummaryMatchesAssemblyAndScreen() {
        let assembly = PuzzleGameAppAssembly(
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 17)
        )
        let fixedDate = Date(timeIntervalSince1970: 1_766_438_400)
        let scene = PuzzleGameAppScene(assembly: assembly, dailyReferenceDate: fixedDate)
        let screen = scene.makeRootScreen()

        XCTAssertEqual(scene.currentBoardSummary, assembly.gameViewModel.currentBoardSummary)
        XCTAssertEqual(scene.boardSummaryAccessibilityLabel, screen.boardSummaryAccessibilityLabel)
        XCTAssertEqual(scene.currentBoardSummary.size, 4)
        XCTAssertEqual(scene.currentBoardSummary.totalCells, 16)
    }

    func testAppSceneBoardSummaryUpdatesOnMoveUndoAndBoardSizeChange() {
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
            generator: SeededGenerator(seed: 23)
        )
        let scene = PuzzleGameAppScene(assembly: assembly)
        let initialLabel = scene.boardSummaryAccessibilityLabel

        assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(scene.currentBoardSummary.score, 4)
        XCTAssertTrue(scene.boardSummaryAccessibilityLabel.contains("score 4"))

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(scene.boardSummaryAccessibilityLabel, initialLabel)

        assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(scene.currentBoardSummary.size, 5)
        XCTAssertTrue(scene.boardSummaryAccessibilityLabel.hasPrefix("5 by 5 board,"))
    }
}
#endif
