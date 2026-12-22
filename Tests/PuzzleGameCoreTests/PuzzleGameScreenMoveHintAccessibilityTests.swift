import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenMoveHintAccessibilityTests: XCTestCase {
    func testMoveHintAccessibilityLabelForMergeSlideAndDeadlock() {
        let mergeBoard = GameBoard(
            cells: [
                [2, 2, 4, 16],
                [4, 8, 32, 16],
                [8, 16, 64, 32],
                [16, 32, 128, 64]
            ],
            score: 0
        )
        let mergeStore = InMemoryGameStateStore()
        try? mergeStore.save(GameSession(board: mergeBoard, bestScore: 0))
        let mergeScreen = PuzzleGameScreen(
            viewModel: PuzzleGameViewModel(
                coordinator: PuzzleGameCoordinator(
                    store: mergeStore,
                    defaultSize: .fourByFour,
                    generator: SeededGenerator(seed: 1)
                )
            ),
            settingsViewModel: PuzzleSettingsViewModel(
                controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
            )
        )
        XCTAssertEqual(mergeScreen.moveHintAccessibilityLabel, "Suggested move up, +32 merge score")

        let slideBoard = GameBoard(
            cells: [
                [0, 2, 4, 8],
                [2, 4, 8, 16],
                [4, 8, 16, 32],
                [8, 16, 32, 64]
            ],
            score: 0
        )
        let slideStore = InMemoryGameStateStore()
        try? slideStore.save(GameSession(board: slideBoard, bestScore: 0))
        let slideScreen = PuzzleGameScreen(
            viewModel: PuzzleGameViewModel(
                coordinator: PuzzleGameCoordinator(
                    store: slideStore,
                    defaultSize: .fourByFour,
                    generator: SeededGenerator(seed: 2)
                )
            ),
            settingsViewModel: PuzzleSettingsViewModel(
                controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
            )
        )
        XCTAssertEqual(slideScreen.moveHintAccessibilityLabel, "Suggested move up, slide only")

        let deadlockedBoard = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 300
        )
        let deadlockedStore = InMemoryGameStateStore()
        try? deadlockedStore.save(GameSession(board: deadlockedBoard, bestScore: 300))
        let deadlockedScreen = PuzzleGameScreen(
            viewModel: PuzzleGameViewModel(
                coordinator: PuzzleGameCoordinator(
                    store: deadlockedStore,
                    defaultSize: .fourByFour,
                    generator: SeededGenerator(seed: 3)
                )
            ),
            settingsViewModel: PuzzleSettingsViewModel(
                controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
            )
        )
        XCTAssertEqual(deadlockedScreen.moveHintAccessibilityLabel, "No move available")
    }
}
#endif
