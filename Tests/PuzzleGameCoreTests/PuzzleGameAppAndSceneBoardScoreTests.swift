import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardScoreTests: XCTestCase {
    private func makeAppAndScene(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        bestScore: Int? = nil,
        seed: UInt64 = 7
    ) -> (PuzzleGameApp, PuzzleGameAppScene) {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: bestScore ?? score))
        let assembly = PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
        )
        let app = PuzzleGameApp(assembly: assembly)
        let scene = app.makeScene()
        return (app, scene)
    }

    func testZeroScoreMatchesGameViewModel() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let (app, scene) = makeAppAndScene(cells: cells, score: 0, bestScore: 100)

        XCTAssertEqual(scene.boardScore, app.assembly.gameViewModel.boardScore)
        XCTAssertEqual(app.boardScore, app.assembly.gameViewModel.boardScore)
        XCTAssertEqual(scene.boardScore, 0)
    }

    func testPositiveScoreMatchesGameViewModel() {
        let cells = [
            [8, 4, 2, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, score: 128)

        XCTAssertEqual(scene.boardScore, app.assembly.gameViewModel.boardScore)
        XCTAssertEqual(app.boardScore, app.assembly.gameViewModel.boardScore)
        XCTAssertEqual(scene.boardScore, 128)
    }

    func testFiveByFiveBoardScoreMatchesGameViewModel() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 16
        let (app, scene) = makeAppAndScene(cells: cells, size: .fiveByFive, score: 512)

        XCTAssertEqual(scene.boardScore, app.assembly.gameViewModel.boardScore)
        XCTAssertEqual(app.boardScore, app.assembly.gameViewModel.boardScore)
        XCTAssertEqual(scene.boardScore, 512)
    }

    func testMergeMoveAndUndoUpdateAppAndSceneBoardScore() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, score: 0)
        XCTAssertEqual(app.boardScore, 0)
        XCTAssertEqual(scene.boardScore, 0)

        app.assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(app.boardScore, 16)
        XCTAssertEqual(scene.boardScore, 16)
        XCTAssertEqual(scene.boardScore, app.assembly.gameViewModel.boardScore)

        app.assembly.gameViewModel.send(.undo)
        XCTAssertEqual(app.boardScore, 0)
        XCTAssertEqual(scene.boardScore, 0)
        XCTAssertEqual(app.boardScore, app.assembly.gameViewModel.boardScore)
    }
}
#endif
