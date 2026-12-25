import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelTileMilestoneTests: XCTestCase {
    func testViewModelWithoutMilestoneControllerLeavesMilestoneStateNil() {
        let store = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 101))
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let screen = PuzzleGameScreen(viewModel: viewModel)
        let rootView = screen.makeRootView()

        XCTAssertNil(viewModel.milestoneSnapshot)
        XCTAssertNil(viewModel.milestoneUnlockNotice)
        XCTAssertNil(viewModel.lastMilestoneStoreError)
        XCTAssertFalse(rootView.shouldShowMilestoneSummary)
        XCTAssertFalse(rootView.shouldShowMilestoneUnlockNotice)
    }

    func testViewModelEvaluatesPersistsDismissesAndResetsMilestones() {
        let gameStore = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [128, 128, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 1_000)
        try? gameStore.save(GameSession(board: board, bestScore: 1_000))

        let milestoneStore = InMemoryTileMilestoneStore()
        let milestoneController = TileMilestoneController(store: milestoneStore)
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 202))
        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            tileMilestoneController: milestoneController
        )

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.milestoneSnapshot?.isReached(.tile256), true)
        XCTAssertEqual(viewModel.milestoneUnlockNotice?.milestone, .tile256)
        XCTAssertNil(viewModel.lastMilestoneStoreError)
        XCTAssertEqual(try? milestoneStore.load(), viewModel.milestoneSnapshot)

        let screen = PuzzleGameScreen(viewModel: viewModel)
        let rootView = screen.makeRootView()
        XCTAssertTrue(rootView.shouldShowMilestoneSummary)
        XCTAssertTrue(rootView.shouldShowMilestoneUnlockNotice)

        rootView.onDismissMilestoneNotice?()
        XCTAssertNil(viewModel.milestoneUnlockNotice)

        viewModel.send(.move(.right))
        XCTAssertNil(viewModel.milestoneUnlockNotice)

        viewModel.resetTileMilestones()
        XCTAssertEqual(viewModel.milestoneSnapshot?.reachedCount, 0)
        XCTAssertNil(try? milestoneStore.load())
    }
}
#endif
