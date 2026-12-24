import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardSizeTests: XCTestCase {
    private func makeAppAndScene(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 7
    ) -> (PuzzleGameApp, PuzzleGameAppScene) {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        let assembly = PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
        )
        let app = PuzzleGameApp(assembly: assembly)
        let scene = app.makeScene()
        return (app, scene)
    }

    func testFourByFourBoardSizeMatchesGameViewModel() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let (app, scene) = makeAppAndScene(cells: cells)

        XCTAssertEqual(scene.boardSize, app.assembly.gameViewModel.boardSize)
        XCTAssertEqual(app.boardSize, app.assembly.gameViewModel.boardSize)
        XCTAssertEqual(scene.boardSize, 4)
    }

    func testFiveByFiveBoardSizeMatchesGameViewModel() {
        let cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        let (app, scene) = makeAppAndScene(cells: cells, size: .fiveByFive)

        XCTAssertEqual(scene.boardSize, app.assembly.gameViewModel.boardSize)
        XCTAssertEqual(app.boardSize, app.assembly.gameViewModel.boardSize)
        XCTAssertEqual(scene.boardSize, 5)
    }

    func testSelectBoardSizeUpdatesAppAndSceneBoardSize() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let (app, scene) = makeAppAndScene(cells: cells)
        XCTAssertEqual(app.boardSize, 4)
        XCTAssertEqual(scene.boardSize, 4)

        app.assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(app.boardSize, 5)
        XCTAssertEqual(scene.boardSize, 5)
        XCTAssertEqual(scene.boardSize, app.assembly.gameViewModel.boardSize)

        app.assembly.gameViewModel.send(.selectBoardSize(.fourByFour))
        XCTAssertEqual(app.boardSize, 4)
        XCTAssertEqual(scene.boardSize, 4)
        XCTAssertEqual(app.boardSize, app.assembly.gameViewModel.boardSize)
    }

    func testStartDailyChallengeUpdatesAppAndSceneBoardSizeWhenSpecified() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let (app, scene) = makeAppAndScene(cells: cells)
        XCTAssertEqual(app.boardSize, 4)

        app.assembly.gameViewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: .fiveByFive)
        XCTAssertEqual(app.boardSize, 5)
        XCTAssertEqual(scene.boardSize, 5)
        XCTAssertEqual(scene.boardSize, app.assembly.gameViewModel.boardSize)
    }
}
#endif
