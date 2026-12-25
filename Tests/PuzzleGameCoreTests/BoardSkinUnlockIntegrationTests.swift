import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class BoardSkinUnlockIntegrationTests: XCTestCase {
    func testViewModelUnlocksWithCoinsSelectsAndGuardsDuplicates() {
        let gameStore = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 301))
        let coinStore = InMemoryCoinWalletStore(initialSnapshot: CoinWalletSnapshot(balance: 200))
        let coinController = CoinWalletController(store: coinStore)
        let skinStore = InMemoryBoardSkinUnlockStore()
        let skinController = BoardSkinUnlockController(store: skinStore)

        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            coinWalletController: coinController,
            boardSkinController: skinController
        )

        XCTAssertFalse(viewModel.unlockBoardSkin(.ocean))
        XCTAssertEqual(viewModel.lastCoinWalletError, .insufficientFunds(required: 500, available: 200))
        XCTAssertEqual(viewModel.boardSkinSnapshot?.isUnlocked(.ocean), false)

        XCTAssertTrue(viewModel.unlockBoardSkin(.midnight))
        XCTAssertEqual(viewModel.coinWalletSnapshot?.balance, 50)
        XCTAssertEqual(viewModel.boardSkinSnapshot?.isUnlocked(.midnight), true)
        XCTAssertNil(viewModel.lastBoardSkinError)

        XCTAssertTrue(viewModel.selectBoardSkin(.midnight))
        XCTAssertEqual(viewModel.boardSkinSnapshot?.selectedSkin, .midnight)

        XCTAssertFalse(viewModel.unlockBoardSkin(.midnight))
        XCTAssertEqual(viewModel.lastBoardSkinError, .skinAlreadyUnlocked(.midnight))
        XCTAssertEqual(viewModel.coinWalletSnapshot?.balance, 50)

        let rootView = PuzzleGameScreen(viewModel: viewModel).makeRootView()
        XCTAssertTrue(rootView.shouldShowBoardSkinGalleryCard)
        XCTAssertTrue(rootView.shouldShowBoardSkinError)

        viewModel.resetBoardSkins()
        XCTAssertEqual(viewModel.boardSkinSnapshot?.unlockedSkins, [.classic])
        XCTAssertEqual(viewModel.boardSkinSnapshot?.selectedSkin, .classic)
        XCTAssertNil(viewModel.lastBoardSkinError)
    }

    func testFileBackedAssemblyPersistsSkinsAndRecoversFromCorruptedStore() {
        let suiteName = "BoardSkinUnlockIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-board-skins-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let skinKey = "test.board_skins.v1"
        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 302),
            userDefaults: defaults,
            boardSkinKey: skinKey
        )
        _ = firstAssembly.coinWalletController.earn(200, kind: .dailyBonus)
        XCTAssertTrue(firstAssembly.unlockBoardSkin(.midnight))
        XCTAssertTrue(firstAssembly.selectBoardSkin(.midnight))

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 302),
            userDefaults: defaults,
            boardSkinKey: skinKey
        )
        XCTAssertEqual(secondAssembly.boardSkinSnapshot?.selectedSkin, .midnight)

        secondAssembly.resetAllPlayerProgress()
        XCTAssertEqual(secondAssembly.boardSkinSnapshot?.selectedSkin, .classic)
        XCTAssertEqual(secondAssembly.boardSkinSnapshot?.unlockedSkins, [.classic])

        defaults.set(Data("corrupted".utf8), forKey: skinKey)
        let brokenAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 302),
            userDefaults: defaults,
            boardSkinKey: skinKey
        )
        XCTAssertEqual(brokenAssembly.lastBoardSkinError, .corruptedData)

        let brokenRootView = brokenAssembly.makeScreen().makeRootView()
        XCTAssertTrue(brokenRootView.shouldShowBoardSkinError)

        brokenAssembly.resetBoardSkins()
        XCTAssertNil(brokenAssembly.lastBoardSkinError)
    }
}
#endif
