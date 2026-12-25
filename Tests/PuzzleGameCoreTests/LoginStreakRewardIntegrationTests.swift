import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class LoginStreakRewardIntegrationTests: XCTestCase {
    func testViewModelClaimsDailyRewardGrantsCoinsAndHintsAndGuardsDuplicates() {
        let gameStore = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 101))
        let loginStreakStore = InMemoryLoginStreakRewardStore()
        let loginStreakController = LoginStreakRewardController(store: loginStreakStore)
        let coinStore = InMemoryCoinWalletStore()
        let coinController = CoinWalletController(store: coinStore)
        let hintStore = InMemoryHintQuotaStore()
        let hintController = HintQuotaController(store: hintStore)

        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            coinWalletController: coinController,
            hintQuotaController: hintController,
            loginStreakController: loginStreakController
        )

        let day1 = Date(timeIntervalSince1970: 1_700_000_000)
        let day2 = day1.addingTimeInterval(86_400)
        let day3 = day2.addingTimeInterval(86_400)

        let firstTier = viewModel.claimLoginStreakReward(on: day1)
        XCTAssertEqual(firstTier?.dayNumber, 1)
        XCTAssertEqual(viewModel.coinWalletSnapshot?.balance, firstTier?.coinAmount)
        XCTAssertNil(viewModel.lastLoginStreakError)

        let duplicateTier = viewModel.claimLoginStreakReward(on: day1)
        XCTAssertNil(duplicateTier)
        XCTAssertEqual(viewModel.lastLoginStreakError, .alreadyClaimedToday)
        XCTAssertEqual(viewModel.coinWalletSnapshot?.balance, firstTier?.coinAmount)

        XCTAssertTrue(hintController.consumeHint(at: day1))
        let initialHints = viewModel.hintQuotaSnapshot?.availableHints ?? 0
        _ = viewModel.claimLoginStreakReward(on: day2)
        let thirdTier = viewModel.claimLoginStreakReward(on: day3)
        XCTAssertEqual(thirdTier?.dayNumber, 3)
        XCTAssertEqual(thirdTier?.bonusHintCount, 1)
        XCTAssertEqual(viewModel.hintQuotaSnapshot?.availableHints, initialHints + 1)

        let rootView = PuzzleGameScreen(viewModel: viewModel).makeRootView()
        XCTAssertTrue(rootView.shouldShowLoginStreakCard)
        XCTAssertFalse(rootView.shouldShowLoginStreakError)

        viewModel.resetLoginStreak()
        XCTAssertEqual(viewModel.loginStreakSnapshot?.currentStreak, 0)
        XCTAssertNil(viewModel.lastLoginStreakError)
    }

    func testFileBackedAssemblyPersistsStreakAndRecoversFromCorruptedStore() {
        let suiteName = "LoginStreakRewardIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-login-streak-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let streakKey = "test.login_streak.v1"
        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 102),
            userDefaults: defaults,
            loginStreakKey: streakKey
        )
        let day1 = Date(timeIntervalSince1970: 1_700_000_000)
        _ = firstAssembly.claimLoginStreakReward(on: day1)
        XCTAssertEqual(firstAssembly.loginStreakSnapshot?.currentStreak, 1)

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 102),
            userDefaults: defaults,
            loginStreakKey: streakKey
        )
        XCTAssertEqual(secondAssembly.loginStreakSnapshot?.currentStreak, 1)

        secondAssembly.resetAllPlayerProgress()
        XCTAssertEqual(secondAssembly.loginStreakSnapshot?.currentStreak, 0)

        defaults.set(Data("corrupted".utf8), forKey: streakKey)
        let brokenAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 102),
            userDefaults: defaults,
            loginStreakKey: streakKey
        )
        XCTAssertEqual(brokenAssembly.lastLoginStreakError, .corruptedData)

        let brokenRootView = brokenAssembly.makeScreen().makeRootView()
        XCTAssertTrue(brokenRootView.shouldShowLoginStreakError)

        brokenAssembly.resetLoginStreak()
        XCTAssertNil(brokenAssembly.lastLoginStreakError)
        XCTAssertEqual(brokenAssembly.loginStreakSnapshot?.currentStreak, 0)
    }
}
#endif
