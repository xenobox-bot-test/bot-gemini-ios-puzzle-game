import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class CoinWalletIntegrationTests: XCTestCase {
    func testViewModelEarnsCoinsOnMoveAndResets() {
        let gameStore = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [16, 16, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 0)
        try? gameStore.save(GameSession(board: board, bestScore: 0))

        let walletStore = InMemoryCoinWalletStore()
        let walletController = CoinWalletController(store: walletStore)
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 11))
        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            coinWalletController: walletController
        )

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.coinWalletSnapshot?.balance, 3)
        XCTAssertEqual(try? walletStore.load(), viewModel.coinWalletSnapshot)

        let rootView = PuzzleGameScreen(viewModel: viewModel).makeRootView()
        XCTAssertTrue(rootView.shouldShowCoinWallet)
        XCTAssertFalse(rootView.shouldShowCoinWalletError)

        viewModel.resetCoinWallet()
        XCTAssertEqual(viewModel.coinWalletSnapshot?.balance, 0)
    }

    func testFinishBonusNotDoubleCountedAfterUndo() {
        let gameStore = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 0)
        try? gameStore.save(GameSession(board: board, bestScore: 0))

        let walletStore = InMemoryCoinWalletStore()
        let walletController = CoinWalletController(store: walletStore)
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 12))
        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            coinWalletController: walletController
        )

        viewModel.send(.move(.left))
        let afterFirstWin = viewModel.coinWalletSnapshot?.transactions.filter { $0.kind == .milestoneBonus }.count
        XCTAssertEqual(afterFirstWin, 1)

        viewModel.send(.undo)
        viewModel.send(.move(.left))
        let afterSecondWin = viewModel.coinWalletSnapshot?.transactions.filter { $0.kind == .milestoneBonus }.count
        XCTAssertEqual(afterSecondWin, 1)
    }

    func testFileBackedAssemblyPersistsWalletAndRecoversFromCorruptedStore() {
        let suiteName = "CoinWalletIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-coin-wallet-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let walletKey = "test.coin_wallet.v1"
        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 13),
            userDefaults: defaults,
            coinWalletKey: walletKey
        )
        XCTAssertTrue(firstAssembly.coinWalletController.earn(50, kind: .dailyBonus))

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 13),
            userDefaults: defaults,
            coinWalletKey: walletKey
        )
        XCTAssertEqual(secondAssembly.coinWalletSnapshot?.balance, 50)

        secondAssembly.resetAllPlayerProgress()
        XCTAssertEqual(secondAssembly.coinWalletSnapshot?.balance, 0)

        defaults.set(Data("corrupted".utf8), forKey: walletKey)
        let brokenAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 13),
            userDefaults: defaults,
            coinWalletKey: walletKey
        )
        XCTAssertEqual(brokenAssembly.lastCoinWalletError, .corruptedData)

        let brokenRootView = brokenAssembly.makeScreen().makeRootView()
        XCTAssertTrue(brokenRootView.shouldShowCoinWalletError)

        brokenAssembly.resetCoinWallet()
        XCTAssertNil(brokenAssembly.lastCoinWalletError)
        XCTAssertEqual(brokenAssembly.coinWalletSnapshot?.balance, 0)
    }
}
#endif
