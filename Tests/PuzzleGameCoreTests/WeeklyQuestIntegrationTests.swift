import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class WeeklyQuestIntegrationTests: XCTestCase {
    func testViewModelClaimsCompletedQuestRewardAndGuardsDuplicates() {
        let referenceDate = Date(timeIntervalSince1970: 1_700_000_000)
        let weekKey = WeeklyQuestCalendar.weekKey(for: referenceDate)
        let seededQuest = WeeklyQuestItem(
            id: "weekly.score.10000",
            title: "Score 10,000 points",
            metric: .scoreTotal,
            targetValue: 10_000,
            rewardCoins: 120,
            progressValue: 10_000,
            isClaimed: false
        )
        let initialSnapshot = WeeklyQuestSnapshot(
            weekKey: weekKey,
            quests: [seededQuest]
        )
        let gameStore = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 201))
        let coinStore = InMemoryCoinWalletStore()
        let coinController = CoinWalletController(store: coinStore)
        let questStore = InMemoryWeeklyQuestStore(initialSnapshot: initialSnapshot)
        let questController = WeeklyQuestController(store: questStore, referenceDate: referenceDate)

        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            coinWalletController: coinController,
            weeklyQuestController: questController
        )

        let reward = viewModel.claimWeeklyQuestReward(questID: seededQuest.id, on: referenceDate)
        XCTAssertEqual(reward, 120)
        XCTAssertEqual(viewModel.coinWalletSnapshot?.balance, 120)
        XCTAssertNil(viewModel.lastWeeklyQuestError)

        let duplicate = viewModel.claimWeeklyQuestReward(questID: seededQuest.id, on: referenceDate)
        XCTAssertNil(duplicate)
        XCTAssertEqual(viewModel.lastWeeklyQuestError, .questAlreadyClaimed)
        XCTAssertEqual(viewModel.coinWalletSnapshot?.balance, 120)

        let rootView = PuzzleGameScreen(viewModel: viewModel).makeRootView()
        XCTAssertTrue(rootView.shouldShowWeeklyQuestCard)
        XCTAssertTrue(rootView.shouldShowWeeklyQuestError)

        viewModel.resetWeeklyQuests(referenceDate: referenceDate)
        XCTAssertEqual(viewModel.weeklyQuestSnapshot?.claimedCount, 0)
        XCTAssertNil(viewModel.lastWeeklyQuestError)
    }

    func testFileBackedAssemblyPersistsQuestsAndRecoversFromCorruptedStore() {
        let suiteName = "WeeklyQuestIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-weekly-quest-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let questKey = "test.weekly_quests.v1"
        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 202),
            userDefaults: defaults,
            weeklyQuestKey: questKey
        )
        firstAssembly.weeklyQuestController.record(metric: .gamesCompleted, delta: 2)
        XCTAssertEqual(
            firstAssembly.weeklyQuestController.snapshot.quests.first(where: { $0.metric == .gamesCompleted })?.progressValue,
            2
        )

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 202),
            userDefaults: defaults,
            weeklyQuestKey: questKey
        )
        XCTAssertEqual(
            secondAssembly.weeklyQuestSnapshot?.quests.first(where: { $0.metric == .gamesCompleted })?.progressValue,
            2
        )

        secondAssembly.resetAllPlayerProgress()
        XCTAssertEqual(
            secondAssembly.weeklyQuestSnapshot?.quests.first(where: { $0.metric == .gamesCompleted })?.progressValue,
            0
        )

        defaults.set(Data("corrupted".utf8), forKey: questKey)
        let brokenAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 202),
            userDefaults: defaults,
            weeklyQuestKey: questKey
        )
        XCTAssertEqual(brokenAssembly.lastWeeklyQuestError, .corruptedData)

        let brokenRootView = brokenAssembly.makeScreen().makeRootView()
        XCTAssertTrue(brokenRootView.shouldShowWeeklyQuestError)

        brokenAssembly.resetWeeklyQuests()
        XCTAssertNil(brokenAssembly.lastWeeklyQuestError)
    }
}
#endif
