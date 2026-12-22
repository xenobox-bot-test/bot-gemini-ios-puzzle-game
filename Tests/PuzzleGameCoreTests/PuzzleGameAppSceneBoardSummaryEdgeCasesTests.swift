import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppSceneBoardSummaryEdgeCasesTests: XCTestCase {
    func testAppSceneBoardSummarySurvivesFileBackedReload() {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("app-scene-summary-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 105)
        )
        let firstScene = PuzzleGameAppScene(assembly: firstAssembly)
        firstAssembly.gameViewModel.send(.move(.left))
        firstAssembly.gameViewModel.send(.move(.up))

        let expectedSummary = firstScene.currentBoardSummary
        let expectedLabel = firstScene.boardSummaryAccessibilityLabel

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 205)
        )
        let secondScene = PuzzleGameAppScene(assembly: secondAssembly)

        XCTAssertEqual(secondScene.currentBoardSummary, expectedSummary)
        XCTAssertEqual(secondScene.boardSummaryAccessibilityLabel, expectedLabel)
    }

    func testAppSceneBoardSummaryTracksDailyChallengeAndReset() {
        let assembly = PuzzleGameAppAssembly(
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 41)
        )
        let fixedDate = Date(timeIntervalSince1970: 1_766_438_400)
        let scene = PuzzleGameAppScene(assembly: assembly, dailyReferenceDate: fixedDate)
        let screen = scene.makeRootScreen()

        screen.triggerDailyChallengeAction()
        XCTAssertEqual(scene.currentBoardSummary.score, 0)
        XCTAssertEqual(scene.currentBoardSummary.status, .playing)
        XCTAssertEqual(scene.boardSummaryAccessibilityLabel, screen.boardSummaryAccessibilityLabel)

        assembly.gameViewModel.send(.move(.left))
        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(scene.currentBoardSummary.score, 0)
        XCTAssertEqual(scene.boardSummaryAccessibilityLabel, screen.boardSummaryAccessibilityLabel)
    }

    func testAppSceneBoardSummaryHandlesDragAndUndo() {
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
            generator: SeededGenerator(seed: 57)
        )
        let scene = PuzzleGameAppScene(assembly: assembly)
        let initialLabel = scene.boardSummaryAccessibilityLabel

        assembly.gameViewModel.handleDrag(dx: 2, dy: 0)
        XCTAssertEqual(scene.boardSummaryAccessibilityLabel, initialLabel)

        assembly.gameViewModel.handleDrag(dx: -120, dy: 0)
        XCTAssertEqual(scene.currentBoardSummary.score, 4)
        XCTAssertTrue(scene.boardSummaryAccessibilityLabel.contains("score 4"))

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(scene.boardSummaryAccessibilityLabel, initialLabel)
    }
}
#endif
