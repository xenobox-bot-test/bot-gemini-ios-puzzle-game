import Foundation
import XCTest
@testable import PuzzleGameCore

final class GameplayEventEndlessAndRestReminderTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testRestReminderTracksDurationOnlyWhenEnabledAndIgnoresUndo() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 8101))
        let viewModel = assembly.gameViewModel

        var disabledMoves = 0
        for direction in [MoveDirection.left, .down, .right, .up] {
            let before = viewModel.rootState.board
            viewModel.send(.move(direction))
            if viewModel.rootState.board != before {
                disabledMoves += 1
            }
            if disabledMoves >= 1 {
                break
            }
        }
        XCTAssertEqual(disabledMoves, 1)
        XCTAssertEqual(viewModel.restReminderSnapshot?.continuousPlaySeconds, 0)

        XCTAssertTrue(assembly.setRestReminderEnabled(true))
        var enabledMoves = 0
        for direction in [MoveDirection.right, .up, .left, .down] {
            let before = viewModel.rootState.board
            viewModel.send(.move(direction))
            if viewModel.rootState.board != before {
                enabledMoves += 1
            }
            if enabledMoves >= 2 {
                break
            }
        }
        XCTAssertGreaterThanOrEqual(enabledMoves, 1)
        let recordedSeconds = viewModel.restReminderSnapshot?.continuousPlaySeconds ?? 0
        XCTAssertGreaterThan(recordedSeconds, 0)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.restReminderSnapshot?.continuousPlaySeconds, recordedSeconds)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(viewModel.restReminderSnapshot?.continuousPlaySeconds, 0)
        XCTAssertEqual(viewModel.restReminderSnapshot?.isEnabled, false)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testEndlessScoreGoalUpdatesOnlyInEndlessMode() throws {
        let gameStore = InMemoryGameStateStore()
        let endlessBoard = GameBoard(
            cells: [
                [2048, 2, 2, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 9_996,
            isEndlessMode: true
        )
        try gameStore.save(GameSession(board: endlessBoard, bestScore: 9_996))

        let endlessAssembly = PuzzleGameAppAssembly(
            gameStore: gameStore,
            generator: SeededGenerator(seed: 8102)
        )
        XCTAssertTrue(endlessAssembly.selectEndlessScoreGoalTarget(.tenThousand))
        XCTAssertEqual(endlessAssembly.endlessScoreGoalSnapshot?.bestEndlessScore, 0)
        XCTAssertFalse(endlessAssembly.endlessScoreGoalSnapshot?.isReached ?? true)

        endlessAssembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(endlessAssembly.endlessScoreGoalSnapshot?.bestEndlessScore, 10_000)
        XCTAssertEqual(endlessAssembly.endlessScoreGoalSnapshot?.isReached, true)
        XCTAssertEqual(endlessAssembly.endlessScoreGoalSnapshot?.goalsReachedCount, 1)

        let normalAssembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 8103))
        normalAssembly.gameViewModel.send(.move(.left))
        normalAssembly.gameViewModel.send(.move(.down))
        XCTAssertEqual(normalAssembly.endlessScoreGoalSnapshot?.bestEndlessScore, 0)
    }
    #endif
}
