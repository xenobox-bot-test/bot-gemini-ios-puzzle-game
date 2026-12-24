import XCTest
@testable import PuzzleGameCore

final class GameHistorySortAndResetTests: XCTestCase {
    private func sampleEntries() -> [GameHistoryEntry] {
        let baseDate = Date(timeIntervalSince1970: 1_700_000_000)
        return [
            GameHistoryEntry(
                score: 1800,
                highestTile: 1024,
                boardSize: 4,
                mode: .classic,
                didWin: false,
                bestCombo: 3,
                finishedAt: baseDate.addingTimeInterval(300)
            ),
            GameHistoryEntry(
                score: 6400,
                highestTile: 4096,
                boardSize: 4,
                mode: .classic,
                didWin: true,
                bestCombo: 7,
                finishedAt: baseDate.addingTimeInterval(100)
            ),
            GameHistoryEntry(
                score: 6400,
                highestTile: 4096,
                boardSize: 5,
                mode: .daily,
                didWin: true,
                bestCombo: 6,
                finishedAt: baseDate.addingTimeInterval(200)
            )
        ]
    }

    func testSortOrderNewestAndHighestScoreWithTieBreaking() {
        let entries = sampleEntries()
        XCTAssertEqual(
            GameHistorySortOrder.newest.sort(entries).map(\.score),
            [1800, 6400, 6400]
        )
        XCTAssertEqual(
            GameHistorySortOrder.newest.sort(entries).map(\.mode),
            [.classic, .daily, .classic]
        )
        XCTAssertEqual(
            GameHistorySortOrder.highestScore.sort(entries).map(\.mode),
            [.daily, .classic, .classic]
        )
        XCTAssertEqual(
            GameHistorySortOrder.highestScore.sort(entries).map(\.score),
            [6400, 6400, 1800]
        )
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testViewModelSortsAndResetsFilterAndSortOrderOnResetStatistics() throws {
        let suiteName = "GameHistorySortAndResetTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let statisticsStore = UserDefaultsGameStatisticsStore(userDefaults: defaults)
        var snapshot = GameStatisticsSnapshot()
        for entry in sampleEntries() {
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
            generator: SeededGenerator(seed: 161),
            statisticsStore: statisticsStore
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let screen = PuzzleGameScreen(viewModel: viewModel)

        XCTAssertEqual(viewModel.selectedHistorySortOrder, .newest)
        XCTAssertEqual(viewModel.filteredRecentGames.first?.score, 1800)

        screen.makeRootView().onSelectHistorySortOrder?(.highestScore)
        XCTAssertEqual(viewModel.selectedHistorySortOrder, .highestScore)
        XCTAssertEqual(screen.makeRootView().filteredRecentGames.first?.score, 6400)
        XCTAssertEqual(screen.makeRootView().filteredRecentGames.first?.mode, .daily)

        viewModel.selectHistoryFilter(.daily)
        XCTAssertEqual(viewModel.filteredRecentGames.count, 1)

        viewModel.resetGameStatistics()
        XCTAssertEqual(viewModel.selectedHistoryFilter, .all)
        XCTAssertEqual(viewModel.selectedHistorySortOrder, .newest)
        XCTAssertTrue(viewModel.filteredRecentGames.isEmpty)
        XCTAssertEqual(screen.makeRootView().selectedHistoryFilter, .all)
        XCTAssertEqual(screen.makeRootView().selectedHistorySortOrder, .newest)
    }
    #endif
}
