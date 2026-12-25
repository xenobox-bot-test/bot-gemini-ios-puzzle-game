import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class MoveUndoQuotaIntegrationTests: XCTestCase {
    func testViewModelConsumesRefillsGrantsAndGuardsExhaustion() {
        let gameStore = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 501))
        let undoStore = InMemoryMoveUndoQuotaStore()
        let undoController = MoveUndoQuotaController(store: undoStore, maxCharges: 2)

        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            moveUndoQuotaController: undoController
        )

        XCTAssertTrue(viewModel.consumeUndoCharge())
        XCTAssertTrue(viewModel.consumeUndoCharge())
        XCTAssertFalse(viewModel.consumeUndoCharge())
        XCTAssertEqual(viewModel.lastMoveUndoQuotaError, .exhausted)
        XCTAssertEqual(viewModel.moveUndoQuotaSnapshot?.remainingCharges, 0)

        let rootView = PuzzleGameScreen(viewModel: viewModel).makeRootView()
        XCTAssertTrue(rootView.shouldShowMoveUndoQuotaBadge)
        XCTAssertTrue(rootView.shouldShowMoveUndoQuotaError)

        viewModel.grantBonusUndoCharges(1)
        XCTAssertEqual(viewModel.moveUndoQuotaSnapshot?.remainingCharges, 1)
        XCTAssertNil(viewModel.lastMoveUndoQuotaError)

        viewModel.send(.startNewGame)
        XCTAssertEqual(viewModel.moveUndoQuotaSnapshot?.remainingCharges, 2)

        viewModel.resetMoveUndoQuota()
        XCTAssertEqual(viewModel.moveUndoQuotaSnapshot?.remainingCharges, 2)
        XCTAssertNil(viewModel.lastMoveUndoQuotaError)
    }

    func testFileBackedAssemblyPersistsQuotaAndRecoversFromCorruptedStore() {
        let suiteName = "MoveUndoQuotaIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-undo-quota-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let quotaKey = "test.undo_quota.v1"
        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 502),
            userDefaults: defaults,
            moveUndoQuotaKey: quotaKey
        )
        XCTAssertTrue(firstAssembly.consumeUndoCharge())
        XCTAssertEqual(firstAssembly.moveUndoQuotaSnapshot?.remainingCharges, 2)

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 502),
            userDefaults: defaults,
            moveUndoQuotaKey: quotaKey
        )
        XCTAssertEqual(secondAssembly.moveUndoQuotaSnapshot?.remainingCharges, 2)

        secondAssembly.resetAllPlayerProgress()
        XCTAssertEqual(secondAssembly.moveUndoQuotaSnapshot?.remainingCharges, 3)

        defaults.set(Data("corrupted".utf8), forKey: quotaKey)
        let brokenAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 502),
            userDefaults: defaults,
            moveUndoQuotaKey: quotaKey
        )
        XCTAssertEqual(brokenAssembly.lastMoveUndoQuotaError, .corruptedData)

        let brokenRootView = brokenAssembly.makeScreen().makeRootView()
        XCTAssertTrue(brokenRootView.shouldShowMoveUndoQuotaError)

        brokenAssembly.resetMoveUndoQuota()
        XCTAssertNil(brokenAssembly.lastMoveUndoQuotaError)
    }
}
#endif
