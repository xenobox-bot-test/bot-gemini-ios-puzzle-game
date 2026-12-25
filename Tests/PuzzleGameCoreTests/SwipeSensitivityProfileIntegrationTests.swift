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
            swipeSensitivityController: sensitivityController,
            quickPauseController: pauseController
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

    func testSwipeSensitivityCardVisualStatesAndDiagonalCallback() {
        var diagonalToggled = false
        let normal = SwipeSensitivityCardView(
            snapshot: SwipeSensitivitySnapshot(preset: .balanced, allowDiagonalTolerance: true),
            onToggleDiagonalTolerance: { diagonalToggled = true }
        )
        XCTAssertEqual(normal.visualState, .normal)
        XCTAssertEqual(normal.diagonalStatusText, "Diagonal On")
        XCTAssertEqual(normal.accessibilitySummary, "Swipe: Balanced (24pt), diagonal on")
        normal.onToggleDiagonalTolerance?()
        XCTAssertTrue(diagonalToggled)

        let strict = SwipeSensitivityCardView(
            snapshot: SwipeSensitivitySnapshot(preset: .low, allowDiagonalTolerance: false)
        )
        XCTAssertEqual(strict.visualState, .warning)
        XCTAssertEqual(strict.diagonalStatusText, "Diagonal Off")
        XCTAssertEqual(strict.accessibilitySummary, "Swipe: Gentle (36pt), diagonal off")
        XCTAssertEqual(strict.accessibilityHint, "Strict cardinal swipes active. Choose a preset or enable diagonal tolerance")

        let corrupted = SwipeSensitivityCardView(
            snapshot: SwipeSensitivitySnapshot(preset: .balanced),
            error: .corruptedData
        )
        XCTAssertEqual(corrupted.visualState, .error)
        XCTAssertEqual(corrupted.summaryText, "Swipe: Error")
        XCTAssertEqual(corrupted.errorDetailText, "Swipe sensitivity settings could not be loaded.")

        let saveFailed = SwipeSensitivityCardView(
            snapshot: SwipeSensitivitySnapshot(preset: .balanced),
            error: .saveFailed
        )
        XCTAssertEqual(saveFailed.visualState, .error)
        XCTAssertEqual(saveFailed.errorDetailText, "Swipe sensitivity changes could not be saved.")
    }
}
#endif
