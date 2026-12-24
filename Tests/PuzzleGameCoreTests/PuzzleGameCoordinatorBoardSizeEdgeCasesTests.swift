import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardSizeEdgeCasesTests: XCTestCase {
    private func makeCoordinator(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 13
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
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let empty = makeCoordinator(cells: emptyCells, size: size)
            XCTAssertEqual(empty.boardSize, n)
            XCTAssertEqual(empty.boardSize, empty.currentRootState.boardSize)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let single = makeCoordinator(cells: singleCells, size: size)
            XCTAssertEqual(single.boardSize, n)
            XCTAssertEqual(single.boardSize, single.currentRootState.boardSize)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let full = makeCoordinator(cells: fullCells, size: size, score: 256)
            XCTAssertEqual(full.boardSize, n)
            XCTAssertEqual(full.boardSize, full.currentRootState.boardSize)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardSizeSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let coordinator = makeCoordinator(cells: cells)
        let initialSize = coordinator.boardSize

        XCTAssertEqual(initialSize, 4)
        XCTAssertEqual(initialSize, coordinator.currentRootState.boardSize)

        coordinator.submit(.left)
        XCTAssertEqual(coordinator.boardSize, 4)
        XCTAssertEqual(coordinator.boardSize, coordinator.currentRootState.boardSize)

        XCTAssertTrue(coordinator.undo())
        XCTAssertEqual(coordinator.boardSize, initialSize)
        XCTAssertEqual(coordinator.boardSize, coordinator.currentRootState.boardSize)

        coordinator.startNewGame()
        XCTAssertEqual(coordinator.boardSize, 4)
        XCTAssertEqual(coordinator.boardSize, coordinator.currentRootState.boardSize)
    }

    func testChangeBoardSizeAndDailyChallengeWithNilSizePreserveCurrentBoardSize() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let coordinator = makeCoordinator(cells: cells, size: .fourByFour)
        XCTAssertEqual(coordinator.boardSize, 4)

        coordinator.changeBoardSize(.fiveByFive)
        XCTAssertEqual(coordinator.boardSize, 5)
        XCTAssertEqual(coordinator.boardSize, coordinator.currentRootState.boardSize)

        coordinator.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertEqual(coordinator.boardSize, 5)
        XCTAssertEqual(coordinator.boardSize, coordinator.currentRootState.boardSize)

        coordinator.changeBoardSize(.fourByFour)
        XCTAssertEqual(coordinator.boardSize, 4)
        XCTAssertEqual(coordinator.boardSize, coordinator.currentRootState.boardSize)
    }
}
