import XCTest
@testable import PuzzleGameCore

final class GameHistoryFilterTests: XCTestCase {
    private func sampleEntries() -> [GameHistoryEntry] {
        let baseDate = Date(timeIntervalSince1970: 1_700_000_000)
        return [
            GameHistoryEntry(
                score: 5200,
                highestTile: 4096,
                boardSize: 4,
                mode: .endless,
                didWin: true,
                bestCombo: 8,
                finishedAt: baseDate.addingTimeInterval(120)
            ),
            GameHistoryEntry(
                score: 2500,
                highestTile: 2048,
                boardSize: 5,
                mode: .daily,
                didWin: true,
                bestCombo: 5,
                finishedAt: baseDate.addingTimeInterval(60)
            ),
            GameHistoryEntry(
                score: 1000,
                highestTile: 512,
                boardSize: 4,
                mode: .classic,
                didWin: false,
                bestCombo: 2,
                finishedAt: baseDate
            )
        ]
    }

    func testGameHistoryFilterMatchesModes() {
        let entries = sampleEntries()
        XCTAssertEqual(entries.filter(GameHistoryFilter.all.matches).count, 3)
        XCTAssertEqual(entries.filter(GameHistoryFilter.classic.matches).map(\.score), [1000])
        XCTAssertEqual(entries.filter(GameHistoryFilter.daily.matches).map(\.score), [2500])
        XCTAssertEqual(entries.filter(GameHistoryFilter.endless.matches).map(\.score), [5200])
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testGameHistorySummaryViewFiltersEntriesEmptyStatesAndAccessibilitySummary() {
        let entries = sampleEntries()

        let allView = GameHistorySummaryView(entries: entries, selectedFilter: .all)
        XCTAssertEqual(allView.filteredEntries.count, 3)
        XCTAssertEqual(allView.accessibilitySummary, "Recent Games, All, 3 games")

        let dailyView = GameHistorySummaryView(entries: entries, selectedFilter: .daily)
        XCTAssertEqual(dailyView.displayedLines, ["Daily · 5×5 · Win · 2500 pts · Max 2048 · Combo 5"])
        XCTAssertEqual(dailyView.accessibilitySummary, "Recent Games, Daily, 1 game")

        let emptyEndlessView = GameHistorySummaryView(
            entries: entries.filter { $0.mode != .endless },
            selectedFilter: .endless
        )
        XCTAssertTrue(emptyEndlessView.filteredEntries.isEmpty)
        XCTAssertEqual(emptyEndlessView.emptyStateText, "No Endless games yet")
        XCTAssertEqual(emptyEndlessView.accessibilitySummary, "Recent Games, Endless, No Endless games yet")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testViewModelAndRootViewWireHistoryFilterSelection() throws {
        let suiteName = "GameHistoryFilterTests.\(UUID().uuidString)"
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
            generator: SeededGenerator(seed: 151),
            statisticsStore: statisticsStore
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let screen = PuzzleGameScreen(viewModel: viewModel)

        XCTAssertEqual(viewModel.selectedHistoryFilter, .all)
        XCTAssertEqual(viewModel.filteredRecentGames.count, 3)

        let initialRoot = screen.makeRootView()
        XCTAssertEqual(initialRoot.selectedHistoryFilter, .all)
        XCTAssertEqual(initialRoot.filteredRecentGames.count, 3)

        initialRoot.onSelectHistoryFilter?(.daily)
        XCTAssertEqual(viewModel.selectedHistoryFilter, .daily)
        XCTAssertEqual(viewModel.filteredRecentGames.map(\.mode), [.daily])

        let filteredRoot = screen.makeRootView()
        XCTAssertEqual(filteredRoot.selectedHistoryFilter, .daily)
        XCTAssertEqual(filteredRoot.filteredRecentGames.map(\.score), [2500])

        viewModel.selectHistoryFilter(.classic)
        XCTAssertEqual(screen.makeRootView().filteredRecentGames.map(\.score), [1000])
    }
    #endif
}
