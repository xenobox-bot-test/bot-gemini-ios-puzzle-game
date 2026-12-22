import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppMoveHintEdgeCasesTests: XCTestCase {
    func testAppMoveHintSurvivesFileBackedReload() {
        let directoryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-app-move-hint-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directoryURL) }

        let fixedDate = Date(timeIntervalSince1970: 1_766_438_400)
        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: directoryURL,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 89)
        )
        let firstApp = PuzzleGameApp(assembly: firstAssembly, dailyReferenceDate: fixedDate)
        firstAssembly.gameViewModel.send(.move(.left))
        firstAssembly.gameViewModel.send(.flushQueue)

        let expectedDirection = firstApp.suggestedMoveDirection
        let expectedScores = MoveDirection.allCases.map { firstApp.mergeScore(for: $0) }
        let expectedLabel = firstApp.moveHintAccessibilityLabel

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: directoryURL,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 777)
        )
        let secondApp = PuzzleGameApp(assembly: secondAssembly, dailyReferenceDate: fixedDate)
        let secondScene = secondApp.makeScene()

        XCTAssertEqual(secondApp.suggestedMoveDirection, expectedDirection)
        XCTAssertEqual(MoveDirection.allCases.map { secondApp.mergeScore(for: $0) }, expectedScores)
        XCTAssertEqual(secondApp.moveHintAccessibilityLabel, expectedLabel)
        XCTAssertEqual(secondApp.moveHintAccessibilityLabel, secondScene.moveHintAccessibilityLabel)
        XCTAssertEqual(secondApp.moveHintAccessibilityLabel, secondScene.makeRootScreen().moveHintAccessibilityLabel)
    }

    func testAppSceneAndScreenMoveHintsStayConsistentAcrossActions() {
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
            generator: SeededGenerator(seed: 97)
        )
        let app = PuzzleGameApp(assembly: assembly, dailyReferenceDate: fixedDate)

        assembly.gameViewModel.send(.swipe(SwipeVector(dx: 5, dy: 0)))
        XCTAssertEqual(app.suggestedMoveDirection, .left)
        XCTAssertEqual(app.mergeScore(for: .left), 8)

        assembly.gameViewModel.send(.swipe(SwipeVector(dx: -60, dy: 0)))
        assembly.gameViewModel.send(.flushQueue)
        let afterSwipeScene = app.makeScene()
        XCTAssertEqual(app.moveHintAccessibilityLabel, afterSwipeScene.moveHintAccessibilityLabel)
        XCTAssertEqual(app.moveHintAccessibilityLabel, afterSwipeScene.makeRootScreen().moveHintAccessibilityLabel)

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(app.suggestedMoveDirection, .left)
        XCTAssertEqual(app.mergeScore(for: .left), 8)

        assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(app.moveHintAccessibilityLabel, app.makeScene().makeRootScreen().moveHintAccessibilityLabel)

        assembly.gameViewModel.send(.startDailyChallenge(date: fixedDate, size: .fourByFour))
        let dailyLabel = app.moveHintAccessibilityLabel
        assembly.gameViewModel.send(.move(.left))
        assembly.gameViewModel.send(.flushQueue)
        assembly.gameViewModel.send(.startDailyChallenge(date: fixedDate, size: .fourByFour))
        XCTAssertEqual(app.moveHintAccessibilityLabel, dailyLabel)

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(app.moveHintAccessibilityLabel, app.makeScene().makeRootScreen().moveHintAccessibilityLabel)
    }
}
#endif
