import XCTest
@testable import PuzzleGameCore

final class GameHistoryResetFiltersTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testResetFiltersButtonVisibilityReflectsActiveFiltersAndCallback() {
        let defaultView = GameHistorySummaryView(
            entries: [],
            onResetFilters: {}
        )
        XCTAssertFalse(defaultView.hasActiveFilters)
        XCTAssertFalse(defaultView.shouldShowResetFiltersButton)

        let modeFiltered = GameHistorySummaryView(
            entries: [],
            selectedFilter: .daily,
            onResetFilters: {}
        )
        XCTAssertTrue(modeFiltered.hasActiveFilters)
        XCTAssertTrue(modeFiltered.shouldShowResetFiltersButton)

        let sizeFiltered = GameHistorySummaryView(
            entries: [],
            selectedBoardSizeFilter: .fiveByFive,
            onResetFilters: {}
        )
        XCTAssertTrue(sizeFiltered.hasActiveFilters)
        XCTAssertTrue(sizeFiltered.shouldShowResetFiltersButton)

        let sortChanged = GameHistorySummaryView(
            entries: [],
            selectedSortOrder: .highestScore,
            onResetFilters: {}
        )
        XCTAssertTrue(sortChanged.hasActiveFilters)
        XCTAssertTrue(sortChanged.shouldShowResetFiltersButton)

        let noCallback = GameHistorySummaryView(
            entries: [],
            selectedFilter: .endless,
            onResetFilters: nil
        )
        XCTAssertTrue(noCallback.hasActiveFilters)
        XCTAssertFalse(noCallback.shouldShowResetFiltersButton)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testResetHistoryFiltersPreservesEntriesWhileRestoringDefaults() throws {
        let suiteName = "GameHistoryResetFiltersTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let statisticsStore = UserDefaultsGameStatisticsStore(userDefaults: defaults)
        var snapshot = GameStatisticsSnapshot()
        snapshot.apply(
            GameStatisticsRecordInput(
                score: 2400,
                highestTile: 1024,
                bestCombo: 4,
                didWin: false,
                isDailyChallenge: true,
                boardSize: 5,
                isEndlessMode: false,
                finishedAt: Date(timeIntervalSince1970: 1_700_000_000)
            )
        )
        try statisticsStore.save(snapshot)

        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 181),
            statisticsStore: statisticsStore
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let screen = PuzzleGameScreen(viewModel: viewModel)

        XCTAssertFalse(viewModel.hasActiveHistoryFilters)
        XCTAssertFalse(screen.makeRootView().hasActiveHistoryFilters)

        viewModel.selectHistoryFilter(.classic)
        viewModel.selectHistoryBoardSizeFilter(.fourByFour)
        viewModel.selectHistorySortOrder(.highestScore)

        XCTAssertTrue(viewModel.hasActiveHistoryFilters)
        XCTAssertTrue(screen.makeRootView().hasActiveHistoryFilters)
        XCTAssertTrue(viewModel.filteredRecentGames.isEmpty)

        screen.makeRootView().onResetHistoryFilters?()

        XCTAssertFalse(viewModel.hasActiveHistoryFilters)
        XCTAssertFalse(screen.makeRootView().hasActiveHistoryFilters)
        XCTAssertEqual(viewModel.selectedHistoryFilter, .all)
        XCTAssertEqual(viewModel.selectedHistoryBoardSizeFilter, .all)
        XCTAssertEqual(viewModel.selectedHistorySortOrder, .newest)
        XCTAssertEqual(viewModel.filteredRecentGames.count, 1)
        XCTAssertEqual(viewModel.filteredRecentGames[0].score, 2400)
    }
    #endif
}
