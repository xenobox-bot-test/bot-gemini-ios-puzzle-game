import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardSummaryEdgeCasesTests: XCTestCase {
    func testRootStateBoardSummarySurvivesFileBackedCoordinatorReload() {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("root-summary-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        let fileURL = tempDir.appendingPathComponent("game-state.json")

        let firstStore = FileGameStateStore(fileURL: fileURL)
        let firstCoordinator = PuzzleGameCoordinator(
            store: firstStore,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 101)
        )
        _ = firstCoordinator.submit(.left)
        _ = firstCoordinator.submit(.up)
        XCTAssertNil(firstCoordinator.lastSaveError)

        let expectedSummary = PuzzleRootState.from(controller: firstCoordinator.controller).boardSummary

        let secondStore = FileGameStateStore(fileURL: fileURL)
        let secondCoordinator = PuzzleGameCoordinator(
            store: secondStore,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 202)
        )
        XCTAssertNil(secondCoordinator.lastRestoreError)

        let reloadedSummary = PuzzleRootState.from(controller: secondCoordinator.controller).boardSummary
        XCTAssertEqual(reloadedSummary, expectedSummary)
    }

    func testRootStateBoardSummaryReflectsWonAndLostStatuses() {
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
        XCTAssertEqual(wonState.boardSummary.status, .won)
        XCTAssertEqual(wonState.boardSummary.highestTile, 2048)
        XCTAssertEqual(wonState.boardSummary.occupiedCells, 2)
        XCTAssertEqual(wonState.boardSummary.emptyCells, 14)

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
        XCTAssertEqual(lostState.boardSummary.status, .lost)
        XCTAssertEqual(lostState.boardSummary.occupiedCells, 16)
        XCTAssertEqual(lostState.boardSummary.emptyCells, 0)
        XCTAssertFalse(lostState.boardSummary.hasMergeableMove)
    }

    func testRootStateBoardSummaryTracksBoardSizeChanges() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 55)
        )

        coordinator.changeBoardSize(.fiveByFive)
        let largeSummary = PuzzleRootState.from(controller: coordinator.controller).boardSummary
        XCTAssertEqual(largeSummary.size, 5)
        XCTAssertEqual(largeSummary.totalCells, 25)

        coordinator.changeBoardSize(.fourByFour)
        let standardSummary = PuzzleRootState.from(controller: coordinator.controller).boardSummary
        XCTAssertEqual(standardSummary.size, 4)
        XCTAssertEqual(standardSummary.totalCells, 16)
    }
}
