import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblySummaryAndScoreTests: XCTestCase {
    func testAssemblySummaryAndMergeScoreMatchSceneAndApp() {
        let board = GameBoard(
            cells: [
                [4, 4, 0, 0],
                [2, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 16
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: 32))
        let assembly = PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 163)
        )
        let scene = PuzzleGameAppScene(assembly: assembly)
        let app = PuzzleGameApp(assembly: assembly)

        XCTAssertEqual(assembly.currentBoardSummary, scene.currentBoardSummary)
        XCTAssertEqual(assembly.currentBoardSummary, app.currentBoardSummary)
        XCTAssertEqual(assembly.boardSummaryAccessibilityLabel, scene.boardSummaryAccessibilityLabel)
        XCTAssertEqual(assembly.boardSummaryAccessibilityLabel, app.boardSummaryAccessibilityLabel)

        for direction in MoveDirection.allCases {
            XCTAssertEqual(assembly.mergeScore(for: direction), scene.mergeScore(for: direction))
            XCTAssertEqual(assembly.mergeScore(for: direction), app.mergeScore(for: direction))
        }
        XCTAssertEqual(assembly.mergeScore(for: .left), 8)
        XCTAssertEqual(assembly.mergeScore(for: .right), 8)
        XCTAssertEqual(assembly.mergeScore(for: .up), 0)
        XCTAssertEqual(assembly.mergeScore(for: .down), 0)
    }

    func testAssemblyMergeScoreOnDeadlockedBoardIsZeroForAllDirections() {
        let deadlockedBoard = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 100
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: deadlockedBoard, bestScore: 100))
        let assembly = PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 167)
        )

        for direction in MoveDirection.allCases {
            XCTAssertEqual(assembly.mergeScore(for: direction), 0)
        }
    }
}
#endif
