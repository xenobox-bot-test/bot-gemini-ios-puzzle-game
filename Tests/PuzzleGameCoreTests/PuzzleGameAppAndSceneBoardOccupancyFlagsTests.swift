import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardOccupancyFlagsTests: XCTestCase {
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

    func testEmptyBoardReportsIsBoardEmptyTrueAndIsBoardFullFalse() {
        let (app, scene) = makeAppAndScene(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertTrue(scene.isBoardEmpty)
        XCTAssertFalse(scene.isBoardFull)
        XCTAssertTrue(app.isBoardEmpty)
        XCTAssertFalse(app.isBoardFull)
    }

    func testPartiallyFilledBoardReportsNeitherEmptyNorFull() {
        let (app, scene) = makeAppAndScene(cells: [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertFalse(scene.isBoardEmpty)
        XCTAssertFalse(scene.isBoardFull)
        XCTAssertFalse(app.isBoardEmpty)
        XCTAssertFalse(app.isBoardFull)
    }

    func testFullBoardReportsIsBoardEmptyFalseAndIsBoardFullTrue() {
        let (app, scene) = makeAppAndScene(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertFalse(scene.isBoardEmpty)
        XCTAssertTrue(scene.isBoardFull)
        XCTAssertFalse(app.isBoardEmpty)
        XCTAssertTrue(app.isBoardFull)
    }
}
#endif
