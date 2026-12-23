import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardFillRatioEdgeCasesTests: XCTestCase {
    private func makeCoordinator(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 7
    ) -> PuzzleGameCoordinator {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameCoordinator(
            store: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let total = Double(n * n)
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyCoordinator = makeCoordinator(cells: emptyCells, size: size)
            XCTAssertEqual(emptyCoordinator.boardFillRatio, 0.0, accuracy: 0.0001)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleCoordinator = makeCoordinator(cells: singleCells, size: size)
            XCTAssertEqual(singleCoordinator.boardFillRatio, 1.0 / total, accuracy: 0.0001)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullCoordinator = makeCoordinator(cells: fullCells, size: size)
            XCTAssertEqual(fullCoordinator.boardFillRatio, 1.0, accuracy: 0.0001)
        }
    }

    func testSingleEmptyCellRemainingMatchesExpectedRatio() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let coordinator = makeCoordinator(cells: cells, score: 100)

        XCTAssertEqual(coordinator.boardFillRatio, 15.0 / 16.0, accuracy: 0.0001)
        XCTAssertEqual(coordinator.boardFillRatio, coordinator.currentRootState.boardFillRatio, accuracy: 0.0001)
    }

    func testMergeMoveAndUndoPreserveBoardFillRatioSynchronization() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let coordinator = makeCoordinator(cells: cells, seed: 13)
        XCTAssertEqual(coordinator.boardFillRatio, 1.0, accuracy: 0.0001)

        coordinator.submit(.left)
        XCTAssertEqual(coordinator.boardFillRatio, coordinator.currentRootState.boardFillRatio, accuracy: 0.0001)

        XCTAssertTrue(coordinator.undo())
        XCTAssertEqual(coordinator.boardFillRatio, 1.0, accuracy: 0.0001)
    }
}
