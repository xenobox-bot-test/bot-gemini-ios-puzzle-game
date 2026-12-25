import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class ComboStreakBannerIntegrationTests: XCTestCase {
    func testViewModelRecordsComboValidatesInputAndResets() {
        let gameStore = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 601))
        let comboStore = InMemoryComboStreakStore()
        let comboController = ComboStreakController(store: comboStore)

        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            comboStreakController: comboController
        )

        XCTAssertTrue(viewModel.recordComboStreak(4))
        XCTAssertEqual(viewModel.comboStreakSnapshot?.activeTier, .superCombo)
        XCTAssertEqual(viewModel.comboStreakSnapshot?.bestCombo, 4)
        XCTAssertNil(viewModel.lastComboStreakError)

        XCTAssertFalse(viewModel.recordComboStreak(-2))
        XCTAssertEqual(viewModel.lastComboStreakError, .invalidComboCount)

        let rootView = PuzzleGameScreen(viewModel: viewModel).makeRootView()
        XCTAssertTrue(rootView.shouldShowComboStreakBadge)
        XCTAssertTrue(rootView.shouldShowComboStreakError)

        viewModel.send(.startNewGame)
        XCTAssertEqual(viewModel.comboStreakSnapshot?.currentCombo, 0)
        XCTAssertEqual(viewModel.comboStreakSnapshot?.bestCombo, 4)

        viewModel.resetComboStreak()
        XCTAssertEqual(viewModel.comboStreakSnapshot?.bestCombo, 0)
        XCTAssertNil(viewModel.lastComboStreakError)
    }

    func testFileBackedAssemblyPersistsComboAndRecoversFromCorruptedStore() {
        let suiteName = "ComboStreakBannerIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-combo-streak-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let comboKey = "test.combo_streak.v1"
        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 602),
            userDefaults: defaults,
            comboStreakKey: comboKey
        )
        XCTAssertTrue(firstAssembly.recordComboStreak(5))

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 602),
            userDefaults: defaults,
            comboStreakKey: comboKey
        )
        XCTAssertEqual(secondAssembly.comboStreakSnapshot?.bestCombo, 5)

        secondAssembly.resetAllPlayerProgress()
        XCTAssertEqual(secondAssembly.comboStreakSnapshot?.bestCombo, 0)

        defaults.set(Data("corrupted".utf8), forKey: comboKey)
        let brokenAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 602),
            userDefaults: defaults,
            comboStreakKey: comboKey
        )
        XCTAssertEqual(brokenAssembly.lastComboStreakError, .corruptedData)

        let brokenRootView = brokenAssembly.makeScreen().makeRootView()
        XCTAssertTrue(brokenRootView.shouldShowComboStreakError)

        brokenAssembly.resetComboStreak()
        XCTAssertNil(brokenAssembly.lastComboStreakError)
    }
}
#endif
