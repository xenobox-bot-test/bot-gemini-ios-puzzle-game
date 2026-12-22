import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppSceneMoveHintEdgeCasesTests: XCTestCase {
    func testAppSceneMoveHintSurvivesFileBackedReload() {
        let directoryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-scene-move-hint-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directoryURL) }

        let fixedDate = Date(timeIntervalSince1970: 1_766_438_400)
        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: directoryURL,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 71)
        )
        let firstScene = PuzzleGameAppScene(assembly: firstAssembly, dailyReferenceDate: fixedDate)
        firstAssembly.gameViewModel.send(.move(.left))
        firstAssembly.gameViewModel.send(.flushQueue)

        let expectedDirection = firstScene.suggestedMoveDirection
        let expectedScores = MoveDirection.allCases.map { firstScene.mergeScore(for: $0) }
        let expectedLabel = firstScene.moveHintAccessibilityLabel

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: directoryURL,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 999)
        )
        let secondScene = PuzzleGameAppScene(assembly: secondAssembly, dailyReferenceDate: fixedDate)

        XCTAssertEqual(secondScene.suggestedMoveDirection, expectedDirection)
        XCTAssertEqual(MoveDirection.allCases.map { secondScene.mergeScore(for: $0) }, expectedScores)
        XCTAssertEqual(secondScene.moveHintAccessibilityLabel, expectedLabel)
        XCTAssertEqual(secondScene.moveHintAccessibilityLabel, secondScene.makeRootScreen().moveHintAccessibilityLabel)
    }

    func testAppSceneMoveHintTracksSwipeUndoSizeDailyAndReset() {
        let board = GameBoard(
            cells: [
                [4, 4, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: 0))
        let fixedDate = Date(timeIntervalSince1970: 1_766_438_400)
        let assembly = PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 73)
        )
        let scene = PuzzleGameAppScene(assembly: assembly, dailyReferenceDate: fixedDate)

        assembly.gameViewModel.send(.swipe(SwipeVector(dx: 5, dy: 0)))
        XCTAssertEqual(scene.suggestedMoveDirection, .left)
        XCTAssertEqual(scene.mergeScore(for: .left), 8)

        assembly.gameViewModel.send(.swipe(SwipeVector(dx: -60, dy: 0)))
        assembly.gameViewModel.send(.flushQueue)
        XCTAssertEqual(scene.moveHintAccessibilityLabel, scene.makeRootScreen().moveHintAccessibilityLabel)

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(scene.suggestedMoveDirection, .left)
        XCTAssertEqual(scene.mergeScore(for: .left), 8)

        assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(scene.moveHintAccessibilityLabel, scene.makeRootScreen().moveHintAccessibilityLabel)

        assembly.gameViewModel.send(.startDailyChallenge(date: fixedDate, size: .fourByFour))
        let dailyLabel = scene.moveHintAccessibilityLabel
        assembly.gameViewModel.send(.move(.left))
        assembly.gameViewModel.send(.flushQueue)
        assembly.gameViewModel.send(.startDailyChallenge(date: fixedDate, size: .fourByFour))
        XCTAssertEqual(scene.moveHintAccessibilityLabel, dailyLabel)

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(scene.moveHintAccessibilityLabel, scene.makeRootScreen().moveHintAccessibilityLabel)
    }
}
#endif
