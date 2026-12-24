import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardAccessibilityDescriptionTests: XCTestCase {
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

    func testEmptyBoardAccessibilityDescriptionMatchesGameViewModel() {
        let (app, scene) = makeAppAndScene(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(scene.boardAccessibilityDescription, app.assembly.gameViewModel.boardAccessibilityDescription)
        XCTAssertEqual(app.boardAccessibilityDescription, app.assembly.gameViewModel.boardAccessibilityDescription)
        XCTAssertEqual(
            scene.boardAccessibilityDescription,
            "4 by 4 board, 0% full, highest tile 0, score 0, playing, no merges available"
        )
    }

    func testMergeableBoardAccessibilityDescriptionIncludesMergeAvailable() {
        let (app, scene) = makeAppAndScene(cells: [
            [2, 2, 4, 8],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 32)

        XCTAssertEqual(scene.boardAccessibilityDescription, app.assembly.gameViewModel.boardAccessibilityDescription)
        XCTAssertEqual(app.boardAccessibilityDescription, app.assembly.gameViewModel.boardAccessibilityDescription)
        XCTAssertEqual(
            scene.boardAccessibilityDescription,
            "4 by 4 board, 25% full, highest tile 8, score 32, playing, merge available"
        )
    }

    func testFullLockedBoardAccessibilityDescriptionReportsLostAndNoMerges() {
        let (app, scene) = makeAppAndScene(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 300)

        XCTAssertEqual(scene.boardAccessibilityDescription, app.assembly.gameViewModel.boardAccessibilityDescription)
        XCTAssertEqual(app.boardAccessibilityDescription, app.assembly.gameViewModel.boardAccessibilityDescription)
        XCTAssertEqual(
            scene.boardAccessibilityDescription,
            "4 by 4 board, 100% full, highest tile 4, score 300, lost, no merges available"
        )
    }

    func testFiveByFiveBoardAccessibilityDescriptionMatchesGameViewModel() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 2
        cells[2][3] = 4
        let (app, scene) = makeAppAndScene(cells: cells, size: .fiveByFive, score: 16)

        XCTAssertEqual(scene.boardAccessibilityDescription, app.assembly.gameViewModel.boardAccessibilityDescription)
        XCTAssertEqual(app.boardAccessibilityDescription, app.assembly.gameViewModel.boardAccessibilityDescription)
        XCTAssertEqual(
            scene.boardAccessibilityDescription,
            "5 by 5 board, 8% full, highest tile 4, score 16, playing, no merges available"
        )
    }
}
#endif
