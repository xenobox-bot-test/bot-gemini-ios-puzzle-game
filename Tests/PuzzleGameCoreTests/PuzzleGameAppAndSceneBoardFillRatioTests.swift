import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardFillRatioTests: XCTestCase {
    private func makeAppAndScene(cells: [[Int]], score: Int = 0, seed: UInt64 = 7) -> (PuzzleGameApp, PuzzleGameAppScene) {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        let assembly = PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: seed)
        )
        let app = PuzzleGameApp(assembly: assembly)
        let scene = app.makeScene()
        return (app, scene)
    }

    func testEmptyBoardHasZeroFillRatio() {
        let (app, scene) = makeAppAndScene(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(scene.boardFillRatio, 0.0, accuracy: 0.0001)
        XCTAssertEqual(app.boardFillRatio, 0.0, accuracy: 0.0001)
    }

    func testPartiallyFilledBoardMatchesViewModelFillRatio() {
        let (app, scene) = makeAppAndScene(cells: [
            [2, 4, 8, 16],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(scene.boardFillRatio, 0.25, accuracy: 0.0001)
        XCTAssertEqual(scene.boardFillRatio, app.assembly.gameViewModel.boardFillRatio, accuracy: 0.0001)
        XCTAssertEqual(app.boardFillRatio, 0.25, accuracy: 0.0001)
    }

    func testFullBoardHasFillRatioOne() {
        let (app, scene) = makeAppAndScene(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(scene.boardFillRatio, 1.0, accuracy: 0.0001)
        XCTAssertEqual(app.boardFillRatio, 1.0, accuracy: 0.0001)
    }
}
#endif
