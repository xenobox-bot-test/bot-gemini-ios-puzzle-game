import XCTest
@testable import PuzzleGameCore

final class PlayerAchievementIntegrationTests: XCTestCase {
    func testCoordinatorEvaluatesAndPersistsAchievementsOnInitAndEndless() {
        let stateStore = InMemoryGameStateStore()
        let achievementStore = InMemoryPlayerAchievementStore()
        let wonBoard = GameBoard(cells: [
            [2048, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 2048)
        try? stateStore.save(GameSession(board: wonBoard, bestScore: 2048))

        let coordinator = PuzzleGameCoordinator(
            store: stateStore,
            generator: SeededGenerator(seed: 71),
            achievementStore: achievementStore
        )

        XCTAssertEqual(coordinator.achievementSnapshot.unlockedIDs, [.tile512, .tile1024, .tile2048])
        XCTAssertEqual(achievementStore.load().unlockedCount, 3)

        XCTAssertTrue(coordinator.continuePlayingEndless())
        XCTAssertTrue(coordinator.achievementSnapshot.isUnlocked(.firstEndless))
        XCTAssertEqual(achievementStore.load().unlockedCount, 4)
        XCTAssertTrue(coordinator.recentlyUnlockedAchievements.contains(.firstEndless))

        coordinator.clearRecentlyUnlockedAchievements()
        XCTAssertTrue(coordinator.recentlyUnlockedAchievements.isEmpty)
    }

    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testViewModelAndScreenExposeAchievementSnapshot() {
        let stateStore = InMemoryGameStateStore()
        let achievementStore = InMemoryPlayerAchievementStore()
        let wonBoard = GameBoard(cells: [
            [2048, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 2048)
        try? stateStore.save(GameSession(board: wonBoard, bestScore: 2048))

        let coordinator = PuzzleGameCoordinator(
            store: stateStore,
            generator: SeededGenerator(seed: 72),
            achievementStore: achievementStore
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let screen = PuzzleGameScreen(viewModel: viewModel)

        XCTAssertEqual(viewModel.unlockedAchievementCount, 3)
        XCTAssertEqual(viewModel.achievementSummaryText, "3/7 Achievements Unlocked")

        let beforeRoot = screen.makeRootView()
        XCTAssertTrue(beforeRoot.shouldShowAchievementSummary)
        XCTAssertEqual(beforeRoot.achievementSnapshot?.unlockedCount, 3)

        viewModel.continuePlayingEndless()
        XCTAssertEqual(viewModel.unlockedAchievementCount, 4)
        XCTAssertTrue(viewModel.achievementSnapshot.isUnlocked(.firstEndless))
        XCTAssertEqual(viewModel.achievementSummaryText, "4/7 Achievements Unlocked")

        let afterRoot = screen.makeRootView()
        XCTAssertEqual(afterRoot.achievementSnapshot?.unlockedCount, 4)
    }
    @available(macOS 11.0, iOS 14.0, *)
    func testRecentAchievementsClearOnResetSizeChangeAndDailyStartWhilePreservingSnapshot() {
        let wonBoard = GameBoard(cells: [
            [2048, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 2048)

        let makeViewModel: (UInt64) -> (PuzzleGameViewModel, InMemoryPlayerAchievementStore) = { seed in
            let stateStore = InMemoryGameStateStore()
            let achievementStore = InMemoryPlayerAchievementStore()
            try? stateStore.save(GameSession(board: wonBoard, bestScore: 2048))
            let coordinator = PuzzleGameCoordinator(
                store: stateStore,
                generator: SeededGenerator(seed: seed),
                achievementStore: achievementStore
            )
            return (PuzzleGameViewModel(coordinator: coordinator), achievementStore)
        }

        let (newGameVM, newGameStore) = makeViewModel(81)
        XCTAssertEqual(newGameVM.recentlyUnlockedAchievements, [.tile512, .tile1024, .tile2048])
        newGameVM.send(.startNewGame)
        XCTAssertTrue(newGameVM.recentlyUnlockedAchievements.isEmpty)
        XCTAssertEqual(newGameVM.unlockedAchievementCount, 3)
        XCTAssertEqual(newGameStore.load().unlockedCount, 3)

        let (sizeVM, sizeStore) = makeViewModel(82)
        XCTAssertEqual(sizeVM.recentlyUnlockedAchievements, [.tile512, .tile1024, .tile2048])
        sizeVM.send(.selectBoardSize(.fiveByFive))
        XCTAssertTrue(sizeVM.recentlyUnlockedAchievements.isEmpty)
        XCTAssertEqual(sizeVM.unlockedAchievementCount, 3)
        XCTAssertEqual(sizeStore.load().unlockedCount, 3)

        let (dailyVM, dailyStore) = makeViewModel(83)
        XCTAssertEqual(dailyVM.recentlyUnlockedAchievements, [.tile512, .tile1024, .tile2048])
        dailyVM.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: .fourByFour)
        XCTAssertTrue(dailyVM.recentlyUnlockedAchievements.isEmpty)
        XCTAssertEqual(dailyVM.unlockedAchievementCount, 3)
        XCTAssertEqual(dailyStore.load().unlockedCount, 3)
    }
    #endif
}
