import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppBoardSummaryEdgeCasesTests: XCTestCase {
    func testAppBoardSummarySurvivesFileBackedReload() {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("app-summary-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 111)
        )
        let firstApp = PuzzleGameApp(assembly: firstAssembly)
        firstAssembly.gameViewModel.send(.move(.left))
        firstAssembly.gameViewModel.send(.move(.up))

        let expectedSummary = firstApp.currentBoardSummary
        let expectedLabel = firstApp.boardSummaryAccessibilityLabel

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 222)
        )
        let secondApp = PuzzleGameApp(assembly: secondAssembly)

        XCTAssertEqual(secondApp.currentBoardSummary, expectedSummary)
        XCTAssertEqual(secondApp.boardSummaryAccessibilityLabel, expectedLabel)
    }

    func testAppSceneAndScreenSummariesStayConsistentAcrossDailyAndReset() {
        let assembly = PuzzleGameAppAssembly(
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 63)
        )
        let fixedDate = Date(timeIntervalSince1970: 1_766_438_400)
        let app = PuzzleGameApp(assembly: assembly, dailyReferenceDate: fixedDate)
        let scene = app.makeScene()
        let screen = scene.makeRootScreen()

        screen.triggerDailyChallengeAction()
        XCTAssertEqual(app.currentBoardSummary, scene.currentBoardSummary)
        XCTAssertEqual(app.boardSummaryAccessibilityLabel, screen.boardSummaryAccessibilityLabel)
        XCTAssertEqual(app.currentBoardSummary.score, 0)

        assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(app.currentBoardSummary.size, 5)
        XCTAssertEqual(app.boardSummaryAccessibilityLabel, scene.boardSummaryAccessibilityLabel)

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(app.currentBoardSummary.score, 0)
        XCTAssertEqual(app.boardSummaryAccessibilityLabel, screen.boardSummaryAccessibilityLabel)
    }

    func testAppBoardSummaryHandlesShortAndValidDragWithUndo() {
        let board = GameBoard(
            cells: [
                [0, 2, 0, 2],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: 0))

        let assembly = PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 71)
        )
        let app = PuzzleGameApp(assembly: assembly)
        let initialLabel = app.boardSummaryAccessibilityLabel

        assembly.gameViewModel.handleDrag(dx: 2, dy: 0)
        XCTAssertEqual(app.boardSummaryAccessibilityLabel, initialLabel)

        assembly.gameViewModel.handleDrag(dx: -120, dy: 0)
        XCTAssertEqual(app.currentBoardSummary.score, 4)
        XCTAssertTrue(app.boardSummaryAccessibilityLabel.contains("score 4"))

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(app.boardSummaryAccessibilityLabel, initialLabel)
    }
}
#endif
