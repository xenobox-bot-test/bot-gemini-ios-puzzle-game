import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblySummaryAndScoreEdgeCasesTests: XCTestCase {
    func testFileBackedReloadPreservesSummaryAndMergeScores() {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("assembly-summary-score-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }

        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: directory,
            generator: SeededGenerator(seed: 173)
        )
        firstAssembly.triggerSuggestedMove()
        let savedSummary = firstAssembly.currentBoardSummary
        let savedLabel = firstAssembly.boardSummaryAccessibilityLabel
        let savedScores = Dictionary(
            uniqueKeysWithValues: MoveDirection.allCases.map { ($0, firstAssembly.mergeScore(for: $0)) }
        )

        let reloadedAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: directory,
            generator: SeededGenerator(seed: 173)
        )
        XCTAssertEqual(reloadedAssembly.currentBoardSummary, savedSummary)
        XCTAssertEqual(reloadedAssembly.boardSummaryAccessibilityLabel, savedLabel)
        for direction in MoveDirection.allCases {
            XCTAssertEqual(reloadedAssembly.mergeScore(for: direction), savedScores[direction])
        }
    }

    func testTriggerSuggestedMoveUpdatesSummaryAfterMerge() {
        let board = GameBoard(
            cells: [
                [8, 8, 0, 0],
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
            generator: SeededGenerator(seed: 179)
        )

        let initialLabel = assembly.boardSummaryAccessibilityLabel
        XCTAssertEqual(assembly.mergeScore(for: .left), 16)
        assembly.triggerSuggestedMove()
        XCTAssertNotEqual(assembly.boardSummaryAccessibilityLabel, initialLabel)
        XCTAssertEqual(assembly.currentBoardSummary, assembly.gameViewModel.currentBoardSummary)
    }

    func testAllBoardSizeOptionsMatchAcrossAssemblySceneAndApp() {
        for size in BoardSizeOption.allCases {
            let assembly = PuzzleGameAppAssembly(
                gameStore: InMemoryGameStateStore(),
                defaultSize: size,
                generator: SeededGenerator(seed: 181)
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
        }
    }
}
#endif
