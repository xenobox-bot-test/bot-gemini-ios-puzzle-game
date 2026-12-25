import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class BoardPowerUpIntegrationTests: XCTestCase {
    func testViewModelConsumesGrantsAndResetsPowerUps() {
        let gameStore = InMemoryGameStateStore()
        let powerUpStore = InMemoryBoardPowerUpStore(
            initialSnapshot: BoardPowerUpInventorySnapshot(shuffle: 1, removeLowestTile: 0, extraUndo: 1)
        )
        let powerUpController = BoardPowerUpController(store: powerUpStore)
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 31))
        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            powerUpController: powerUpController
        )

        XCTAssertTrue(viewModel.usePowerUp(.shuffle))
        XCTAssertEqual(viewModel.powerUpSnapshot?.count(for: .shuffle), 0)
        XCTAssertFalse(viewModel.usePowerUp(.shuffle))
        XCTAssertEqual(viewModel.lastPowerUpUsageError, .outOfStock(.shuffle))

        let rootView = PuzzleGameScreen(viewModel: viewModel).makeRootView()
        XCTAssertTrue(rootView.shouldShowPowerUps)
        XCTAssertTrue(rootView.shouldShowPowerUpError)

        viewModel.grantPowerUp(.shuffle, amount: 2)
        XCTAssertEqual(viewModel.powerUpSnapshot?.count(for: .shuffle), 2)
        viewModel.dismissPowerUpUsageError()
        XCTAssertNil(viewModel.lastPowerUpUsageError)

        viewModel.resetPowerUps()
        XCTAssertEqual(viewModel.powerUpSnapshot?.count(for: .shuffle), 2)
        XCTAssertNil(viewModel.lastPowerUpUsageError)
    }

    func testFileBackedAssemblyPersistsPowerUpsAndRecoversFromCorruptedStore() {
        let suiteName = "BoardPowerUpIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-power-ups-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let powerUpsKey = "test.power_ups.v1"
        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 32),
            userDefaults: defaults,
            powerUpsKey: powerUpsKey
        )
        XCTAssertTrue(firstAssembly.gameViewModel.usePowerUp(.extraUndo))
        let countAfterConsume = firstAssembly.powerUpSnapshot?.count(for: .extraUndo)

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 32),
            userDefaults: defaults,
            powerUpsKey: powerUpsKey
        )
        XCTAssertEqual(secondAssembly.powerUpSnapshot?.count(for: .extraUndo), countAfterConsume)

        secondAssembly.resetAllPlayerProgress()
        XCTAssertEqual(secondAssembly.powerUpSnapshot?.count(for: .extraUndo), 2)

        defaults.set(Data("corrupted".utf8), forKey: powerUpsKey)
        let brokenAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 32),
            userDefaults: defaults,
            powerUpsKey: powerUpsKey
        )
        XCTAssertEqual(brokenAssembly.lastPowerUpStoreError, .corruptedData)

        let brokenRootView = brokenAssembly.makeScreen().makeRootView()
        XCTAssertTrue(brokenRootView.shouldShowPowerUpError)

        brokenAssembly.resetPowerUps()
        XCTAssertNil(brokenAssembly.lastPowerUpStoreError)
        XCTAssertEqual(brokenAssembly.powerUpSnapshot?.totalCount, 6)
    }
}
#endif
