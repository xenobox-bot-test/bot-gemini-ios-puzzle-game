import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardHighestTileEdgeCasesTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
    }

    func testAllBoardSizeOptionsEmptySingleTileAndDuplicateMaxTile() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyState = makeState(cells: emptyCells)
            XCTAssertEqual(emptyState.boardHighestTile, 0)
            XCTAssertEqual(emptyState.boardHighestTile, emptyState.boardSummary.highestTile)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleState = makeState(cells: singleCells)
            XCTAssertEqual(singleState.boardHighestTile, 2)
            XCTAssertEqual(singleState.boardHighestTile, singleState.boardSummary.highestTile)

            var duplicateMaxCells = emptyCells
            duplicateMaxCells[0][0] = 128
            duplicateMaxCells[n - 1][n - 1] = 128
            duplicateMaxCells[1][1] = 64
            let duplicateMaxState = makeState(cells: duplicateMaxCells)
            XCTAssertEqual(duplicateMaxState.boardHighestTile, 128)
            XCTAssertEqual(duplicateMaxState.boardHighestTile, duplicateMaxState.boardSummary.highestTile)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardHighestTileSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [4, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: 0), bestScore: 0))
        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 13)
        )

        let initialState = coordinator.currentRootState
        XCTAssertEqual(initialState.boardHighestTile, 8)
        XCTAssertEqual(initialState.boardHighestTile, initialState.boardSummary.highestTile)

        coordinator.submit(.left)
        let afterMoveState = coordinator.currentRootState
        XCTAssertEqual(afterMoveState.boardHighestTile, 16)
        XCTAssertEqual(afterMoveState.boardHighestTile, afterMoveState.boardSummary.highestTile)

        XCTAssertTrue(coordinator.undo())
        let afterUndoState = coordinator.currentRootState
        XCTAssertEqual(afterUndoState.boardHighestTile, 8)
        XCTAssertEqual(afterUndoState.boardHighestTile, afterUndoState.boardSummary.highestTile)

        coordinator.startNewGame()
        let newGameState = coordinator.currentRootState
        XCTAssertEqual(newGameState.boardHighestTile, newGameState.boardSummary.highestTile)
        XCTAssertGreaterThan(newGameState.boardHighestTile, 0)
    }
}
