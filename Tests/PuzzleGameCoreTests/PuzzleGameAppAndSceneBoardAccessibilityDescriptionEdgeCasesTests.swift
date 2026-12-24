import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardAccessibilityDescriptionEdgeCasesTests: XCTestCase {
    private func makeAppAndScene(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 13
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

    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let total = n * n
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)

            let (emptyApp, emptyScene) = makeAppAndScene(cells: emptyCells, size: size)
            XCTAssertEqual(emptyScene.boardAccessibilityDescription, emptyApp.assembly.gameViewModel.boardAccessibilityDescription)
            XCTAssertEqual(emptyApp.boardAccessibilityDescription, emptyApp.assembly.gameViewModel.boardAccessibilityDescription)
            XCTAssertTrue(emptyScene.boardAccessibilityDescription.contains("\(n) by \(n) board, 0% full"))
            XCTAssertTrue(emptyScene.boardAccessibilityDescription.contains("no merges available"))

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let (singleApp, singleScene) = makeAppAndScene(cells: singleCells, size: size)
            let expectedSingle = Int(((1.0 / Double(total)) * 100.0).rounded())
            XCTAssertEqual(singleScene.boardAccessibilityDescription, singleApp.assembly.gameViewModel.boardAccessibilityDescription)
            XCTAssertEqual(singleApp.boardAccessibilityDescription, singleApp.assembly.gameViewModel.boardAccessibilityDescription)
            XCTAssertTrue(singleScene.boardAccessibilityDescription.contains("\(expectedSingle)% full"))
            XCTAssertTrue(singleScene.boardAccessibilityDescription.contains("highest tile 2"))

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let (fullApp, fullScene) = makeAppAndScene(cells: fullCells, size: size, score: 256)
            XCTAssertEqual(fullScene.boardAccessibilityDescription, fullApp.assembly.gameViewModel.boardAccessibilityDescription)
            XCTAssertEqual(fullApp.boardAccessibilityDescription, fullApp.assembly.gameViewModel.boardAccessibilityDescription)
            XCTAssertTrue(fullScene.boardAccessibilityDescription.contains("100% full"))
            XCTAssertTrue(fullScene.boardAccessibilityDescription.contains("merge available"))
        }
    }

    func testMergeMoveUndoAndNewGamePreserveAccessibilityDescriptionSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells)
        let initialDescription = scene.boardAccessibilityDescription

        XCTAssertEqual(initialDescription, app.assembly.gameViewModel.boardAccessibilityDescription)
        XCTAssertEqual(app.boardAccessibilityDescription, initialDescription)
        XCTAssertTrue(initialDescription.contains("25% full"))
        XCTAssertTrue(initialDescription.contains("merge available"))

        app.assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(scene.boardAccessibilityDescription, app.assembly.gameViewModel.boardAccessibilityDescription)
        XCTAssertEqual(app.boardAccessibilityDescription, app.assembly.gameViewModel.rootState.boardAccessibilityDescription)

        app.assembly.gameViewModel.send(.undo)
        XCTAssertEqual(scene.boardAccessibilityDescription, initialDescription)
        XCTAssertEqual(app.boardAccessibilityDescription, initialDescription)
        XCTAssertEqual(scene.boardAccessibilityDescription, app.assembly.gameViewModel.boardAccessibilityDescription)

        app.assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(scene.boardAccessibilityDescription, app.assembly.gameViewModel.boardAccessibilityDescription)
        XCTAssertEqual(app.boardAccessibilityDescription, app.assembly.gameViewModel.rootState.boardAccessibilityDescription)
        XCTAssertTrue(scene.boardAccessibilityDescription.contains("4 by 4 board"))
    }
}
#endif
