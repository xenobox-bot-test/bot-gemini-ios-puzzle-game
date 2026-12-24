import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardSizeEdgeCasesTests: XCTestCase {
    private func makeDispatcher(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 13
    ) -> PuzzleGameActionDispatcher {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameActionDispatcher(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
    }

    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let empty = makeDispatcher(cells: emptyCells, size: size)
            XCTAssertEqual(empty.boardSize, n)
            XCTAssertEqual(empty.boardSize, empty.coordinator.boardSize)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let single = makeDispatcher(cells: singleCells, size: size)
            XCTAssertEqual(single.boardSize, n)
            XCTAssertEqual(single.boardSize, single.coordinator.boardSize)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let full = makeDispatcher(cells: fullCells, size: size, score: 256)
            XCTAssertEqual(full.boardSize, n)
            XCTAssertEqual(full.boardSize, full.coordinator.boardSize)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardSizeSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let dispatcher = makeDispatcher(cells: cells)
        let initialSize = dispatcher.boardSize

        XCTAssertEqual(initialSize, 4)
        XCTAssertEqual(initialSize, dispatcher.coordinator.boardSize)

        dispatcher.dispatch(.move(.left))
        XCTAssertEqual(dispatcher.boardSize, 4)
        XCTAssertEqual(dispatcher.boardSize, dispatcher.coordinator.boardSize)

        dispatcher.dispatch(.undo)
        XCTAssertEqual(dispatcher.boardSize, initialSize)
        XCTAssertEqual(dispatcher.boardSize, dispatcher.coordinator.boardSize)

        dispatcher.dispatch(.startNewGame)
        XCTAssertEqual(dispatcher.boardSize, 4)
        XCTAssertEqual(dispatcher.boardSize, dispatcher.coordinator.boardSize)
    }

    func testSelectBoardSizeAndDailyChallengeWithNilSizePreserveCurrentBoardSize() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let dispatcher = makeDispatcher(cells: cells, size: .fourByFour)
        XCTAssertEqual(dispatcher.boardSize, 4)

        dispatcher.dispatch(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(dispatcher.boardSize, 5)
        XCTAssertEqual(dispatcher.boardSize, dispatcher.coordinator.boardSize)

        dispatcher.dispatch(.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil))
        XCTAssertEqual(dispatcher.boardSize, 5)
        XCTAssertEqual(dispatcher.boardSize, dispatcher.coordinator.boardSize)

        dispatcher.dispatch(.selectBoardSize(.fourByFour))
        XCTAssertEqual(dispatcher.boardSize, 4)
        XCTAssertEqual(dispatcher.boardSize, dispatcher.coordinator.boardSize)
    }
}
