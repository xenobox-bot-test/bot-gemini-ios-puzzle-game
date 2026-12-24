import XCTest
@testable import PuzzleGameCore

final class GameHistoryBoardSizeFilterTests: XCTestCase {
    private func sampleEntries() -> [GameHistoryEntry] {
        let baseDate = Date(timeIntervalSince1970: 1_700_000_000)
        return [
            GameHistoryEntry(
                score: 4800,
                highestTile: 2048,
                boardSize: 5,
                mode: .daily,
                didWin: true,
                bestCombo: 6,
                finishedAt: baseDate.addingTimeInterval(300)
            ),
            GameHistoryEntry(
                score: 3200,
                highestTile: 2048,
                boardSize: 4,
                mode: .classic,
                didWin: true,
                bestCombo: 5,
                finishedAt: baseDate.addingTimeInterval(200)
            ),
            GameHistoryEntry(
                score: 1500,
                highestTile: 512,
                boardSize: 4,
                mode: .daily,
                didWin: false,
                bestCombo: 3,
                finishedAt: baseDate.addingTimeInterval(100)
            )
        ]
    }

    func testBoardSizeFilterMatchesExpectedSizes() {
        let entries = sampleEntries()
        XCTAssertEqual(entries.filter(GameHistoryBoardSizeFilter.all.matches).count, 3)
        XCTAssertEqual(entries.filter(GameHistoryBoardSizeFilter.fourByFour.matches).map(\.score), [3200, 1500])
        XCTAssertEqual(entries.filter(GameHistoryBoardSizeFilter.fiveByFive.matches).map(\.score), [4800])
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCombinedModeAndBoardSizeFiltersEmptyStateAndAccessibilitySummary() {
        let entries = sampleEntries()

        let dailyFiveView = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .daily,
            selectedBoardSizeFilter: .fiveByFive
        )
        XCTAssertEqual(dailyFiveView.filteredEntries.map(\.score), [4800])
        XCTAssertEqual(dailyFiveView.accessibilitySummary, "Recent Games, Daily, 5×5, 1 game")

        let classicFiveEmpty = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .classic,
            selectedBoardSizeFilter: .fiveByFive
        )
        XCTAssertTrue(classicFiveEmpty.filteredEntries.isEmpty)
        XCTAssertEqual(classicFiveEmpty.emptyStateText, "No Classic 5×5 games yet")
        XCTAssertEqual(classicFiveEmpty.accessibilitySummary, "Recent Games, Classic, 5×5, No Classic 5×5 games yet")

        let allFiveOnlyEmpty = GameHistorySummaryView(
            entries: entries.filter { $0.boardSize != 5 },
            selectedFilter: .all,
            selectedBoardSizeFilter: .fiveByFive
        )
        XCTAssertEqual(allFiveOnlyEmpty.emptyStateText, "No 5×5 games yet")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testViewModelAndRootViewWireBoardSizeFilterAndReset() throws {
        let suiteName = "GameHistoryBoardSizeFilterTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let statisticsStore = UserDefaultsGameStatisticsStore(userDefaults: defaults)
        var snapshot = GameStatisticsSnapshot()
        for entry in sampleEntries().reversed() {
            snapshot.apply(
                GameStatisticsRecordInput(
                    score: entry.score,
                    highestTile: entry.highestTile,
                    bestCombo: entry.bestCombo,
                    didWin: entry.didWin,
                    isDailyChallenge: entry.mode == .daily,
                    boardSize: entry.boardSize,
                    isEndlessMode: entry.mode == .endless,
                    finishedAt: entry.finishedAt
                )
            )
        }
        try statisticsStore.save(snapshot)

        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 171),
            statisticsStore: statisticsStore
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let screen = PuzzleGameScreen(viewModel: viewModel)

        XCTAssertEqual(viewModel.selectedHistoryBoardSizeFilter, .all)
        screen.makeRootView().onSelectHistoryBoardSizeFilter?(.fourByFour)
        XCTAssertEqual(viewModel.selectedHistoryBoardSizeFilter, .fourByFour)
        XCTAssertEqual(screen.makeRootView().filteredRecentGames.map(\.score), [3200, 1500])

        viewModel.selectHistoryFilter(.daily)
        XCTAssertEqual(viewModel.filteredRecentGames.map(\.score), [1500])

        viewModel.selectHistorySortOrder(.highestScore)
        viewModel.resetGameStatistics()
        XCTAssertEqual(viewModel.selectedHistoryFilter, .all)
        XCTAssertEqual(viewModel.selectedHistoryBoardSizeFilter, .all)
        XCTAssertEqual(viewModel.selectedHistorySortOrder, .newest)
        XCTAssertEqual(screen.makeRootView().selectedHistoryBoardSizeFilter, .all)
        XCTAssertTrue(viewModel.filteredRecentGames.isEmpty)
    }
    #endif
}
