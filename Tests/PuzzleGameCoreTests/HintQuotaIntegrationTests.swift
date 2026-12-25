import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class HintQuotaIntegrationTests: XCTestCase {
    func testViewModelConsumesRechargesAndResetsHintQuota() {
        let gameStore = InMemoryGameStateStore()
        let quotaStore = InMemoryHintQuotaStore()
        let config = HintQuotaConfig(maxHints: 1, rechargeIntervalSeconds: 60)
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let quotaController = HintQuotaController(store: quotaStore, config: config, referenceDate: start)
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 21))
        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            hintQuotaController: quotaController
        )

        XCTAssertTrue(viewModel.consumeHint(at: start))
        XCTAssertEqual(viewModel.hintQuotaSnapshot?.availableHints, 0)
        XCTAssertFalse(viewModel.consumeHint(at: start))
        XCTAssertEqual(viewModel.lastHintQuotaError, .exhausted)

        let rootView = PuzzleGameScreen(viewModel: viewModel).makeRootView()
        XCTAssertTrue(rootView.shouldShowHintQuota)
        XCTAssertTrue(rootView.shouldShowHintQuotaError)

        viewModel.refreshHintQuota(at: start.addingTimeInterval(60))
        XCTAssertEqual(viewModel.hintQuotaSnapshot?.availableHints, 1)

        viewModel.grantBonusHints(1, at: start.addingTimeInterval(60))
        XCTAssertNil(viewModel.lastHintQuotaError)

        viewModel.resetHintQuota(at: start.addingTimeInterval(60))
        XCTAssertEqual(viewModel.hintQuotaSnapshot?.availableHints, 1)
        XCTAssertNil(viewModel.lastHintQuotaError)
    }

    func testFileBackedAssemblyPersistsHintQuotaAndRecoversFromCorruptedStore() {
        let suiteName = "HintQuotaIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-hint-quota-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let hintKey = "test.hint_quota.v1"
        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 22),
            userDefaults: defaults,
            hintQuotaKey: hintKey
        )
        XCTAssertTrue(firstAssembly.gameViewModel.consumeHint())
        let remainingAfterConsume = firstAssembly.hintQuotaSnapshot?.availableHints

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 22),
            userDefaults: defaults,
            hintQuotaKey: hintKey
        )
        XCTAssertEqual(secondAssembly.hintQuotaSnapshot?.availableHints, remainingAfterConsume)

        secondAssembly.resetAllPlayerProgress()
        XCTAssertEqual(secondAssembly.hintQuotaSnapshot?.availableHints, HintQuotaConfig.standard.maxHints)

        defaults.set(Data("corrupted".utf8), forKey: hintKey)
        let brokenAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 22),
            userDefaults: defaults,
            hintQuotaKey: hintKey
        )
        XCTAssertEqual(brokenAssembly.lastHintQuotaError, .corruptedData)

        let brokenRootView = brokenAssembly.makeScreen().makeRootView()
        XCTAssertTrue(brokenRootView.shouldShowHintQuotaError)

        brokenAssembly.resetHintQuota()
        XCTAssertNil(brokenAssembly.lastHintQuotaError)
        XCTAssertEqual(brokenAssembly.hintQuotaSnapshot?.availableHints, HintQuotaConfig.standard.maxHints)
    }

    func testRootViewReceivesHintQuotaCountdownSeconds() {
        let gameStore = InMemoryGameStateStore()
        let quotaStore = InMemoryHintQuotaStore()
        let config = HintQuotaConfig(maxHints: 2, rechargeIntervalSeconds: 120)
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let quotaController = HintQuotaController(store: quotaStore, config: config, referenceDate: start)
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 23))
        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            hintQuotaController: quotaController
        )

        XCTAssertTrue(viewModel.consumeHint(at: start))
        XCTAssertEqual(viewModel.hintQuotaCountdownSeconds(at: start.addingTimeInterval(30)), 90)
        XCTAssertEqual(viewModel.hintQuotaCountdownSeconds(at: start.addingTimeInterval(120)), 0)

        let rootView = PuzzleRootView(
            state: viewModel.rootState,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            hintQuotaSnapshot: viewModel.hintQuotaSnapshot,
            hintQuotaCountdownSeconds: viewModel.hintQuotaCountdownSeconds(at: start.addingTimeInterval(30))
        )
        XCTAssertEqual(rootView.hintQuotaCountdownSeconds, 90)
    }
}
#endif
