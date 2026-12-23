import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyMoveHintActionsEdgeCasesTests: XCTestCase {
    func testFileBackedTriggerSuggestedMovePersistsUpdatedBoardAcrossReload() {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("assembly-move-hint-actions-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }

        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: directory,
            generator: SeededGenerator(seed: 139)
        )
        let initialBoard = firstAssembly.gameViewModel.rootState.board
        firstAssembly.triggerSuggestedMove()
        let updatedBoard = firstAssembly.gameViewModel.rootState.board
        XCTAssertNotEqual(updatedBoard, initialBoard)

        let reloadedAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: directory,
            generator: SeededGenerator(seed: 139)
        )
        XCTAssertEqual(reloadedAssembly.gameViewModel.rootState.board, updatedBoard)
    }

    func testMergeableAndSlideOnlyBoardLabelsOnAssembly() {
        let mergeBoard = GameBoard(
            cells: [
                [4, 4, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let mergeStore = InMemoryGameStateStore()
        try? mergeStore.save(GameSession(board: mergeBoard, bestScore: 0))
        let mergeAssembly = PuzzleGameAppAssembly(
            gameStore: mergeStore,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 149)
        )
        XCTAssertTrue(mergeAssembly.moveHintAccessibilityLabel.contains("merge score"))
        XCTAssertTrue(mergeAssembly.moveHintButtonAccessibilityHint.contains("merge score"))

        let slideBoard = GameBoard(
            cells: [
                [2, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let slideStore = InMemoryGameStateStore()
        try? slideStore.save(GameSession(board: slideBoard, bestScore: 0))
        let slideAssembly = PuzzleGameAppAssembly(
            gameStore: slideStore,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 151)
        )
        XCTAssertTrue(slideAssembly.moveHintAccessibilityLabel.contains("slide only"))
        XCTAssertFalse(slideAssembly.moveHintButtonAccessibilityHint.contains("merge score"))
    }

    func testHiddenMoveHintsKeepsRootViewOnHintNilWhileAssemblyLabelsMatchScreen() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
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
            generator: SeededGenerator(seed: 157)
        )

        assembly.toggleMoveHints()
        let screen = assembly.makeScreen()
        XCTAssertFalse(assembly.isMoveHintVisible)
        XCTAssertNil(screen.makeRootView().onHint)
        XCTAssertEqual(assembly.moveHintAccessibilityLabel, screen.moveHintAccessibilityLabel)
        XCTAssertEqual(assembly.moveHintButtonAccessibilityHint, screen.moveHintButtonAccessibilityHint)
    }
}
#endif
