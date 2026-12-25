import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class SwipeSensitivityProfileIntegrationTests: XCTestCase {
    func testFileBackedAssemblyGestureMapperAndViewsIntegrateSensitivity() {
        let suiteName = "SwipeSensitivityProfileIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-swipe-sens-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let key = "test.swipe_sensitivity.integration.v1"
        let first = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 906),
            userDefaults: defaults,
            swipeSensitivityKey: key
        )
        first.selectSwipeSensitivityPreset(.low)

        let second = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 906),
            userDefaults: defaults,
            swipeSensitivityKey: key
        )
        XCTAssertEqual(second.swipeSensitivitySnapshot?.preset, .low)
        XCTAssertEqual(second.swipeSensitivitySnapshot?.minimumDistance, 36.0)

        let mapper = SwipeGestureMapper()
        let lowSnapshot = SwipeSensitivitySnapshot(preset: .low)
        XCTAssertNil(mapper.direction(for: SwipeVector(dx: 20, dy: 0), sensitivity: lowSnapshot))
        XCTAssertEqual(mapper.direction(for: SwipeVector(dx: 40, dy: 0), sensitivity: lowSnapshot), .right)

        let rootView = second.makeScreen().makeRootView()
        XCTAssertTrue(rootView.shouldShowSwipeSensitivityCard)

        let settingsView = PuzzleSettingsView(
            viewModel: second.settingsViewModel,
            swipeSensitivitySnapshot: second.swipeSensitivitySnapshot
        )
        XCTAssertEqual(settingsView.swipeSensitivitySnapshot?.preset, .low)

        second.resetAllPlayerProgress()
        XCTAssertEqual(second.swipeSensitivitySnapshot?.isDefault, true)

        defaults.set(Data("corrupted".utf8), forKey: key)
        let broken = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 906),
            userDefaults: defaults,
            swipeSensitivityKey: key
        )
        XCTAssertEqual(broken.lastSwipeSensitivityError, .corruptedData)

        broken.resetSwipeSensitivity()
        XCTAssertNil(broken.lastSwipeSensitivityError)
    }

    func testPausedGameBlocksSwipeAndDynamicDragMinimumDistanceMatchesPreset() {
        let store = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 907))
        let pauseController = QuickPauseResumeController(store: InMemoryQuickPauseResumeStore())
        let sensitivityController = SwipeSensitivityController(store: InMemorySwipeSensitivityStore())
        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            quickPauseController: pauseController,
            swipeSensitivityController: sensitivityController
        )

        let screen = PuzzleGameScreen(viewModel: viewModel)
        XCTAssertEqual(screen.effectiveDragMinimumDistance, 24.0)

        viewModel.selectSwipeSensitivityPreset(.low)
        XCTAssertEqual(screen.effectiveDragMinimumDistance, 36.0)

        viewModel.selectSwipeSensitivityPreset(.high)
        XCTAssertEqual(screen.effectiveDragMinimumDistance, 14.0)

        let boardBefore = viewModel.rootState.board
        XCTAssertTrue(viewModel.pauseGame())
        viewModel.handleDrag(dx: 80, dy: 0)
        viewModel.applySuggestedMove()
        XCTAssertEqual(viewModel.rootState.board, boardBefore)
    }
}
#endif
