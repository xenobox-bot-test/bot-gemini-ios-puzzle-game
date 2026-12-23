import XCTest
@testable import PuzzleGameCore

final class PuzzleSettingsViewMoveHintsTests: XCTestCase {
    func testControllerDispatchToggleMoveHintsPersistsAndResets() throws {
        let store = InMemoryPuzzleSettingsStore()
        let controller = PuzzleSettingsController(store: store)
        XCTAssertTrue(controller.settings.showMoveHints)

        let updated = controller.dispatch(.toggleMoveHints)
        XCTAssertFalse(updated.showMoveHints)
        XCTAssertNil(controller.lastSaveError)
        XCTAssertEqual(try store.load()?.showMoveHints, false)

        let restored = PuzzleSettingsController(store: store)
        XCTAssertFalse(restored.settings.showMoveHints)

        let reset = restored.dispatch(.resetDefaults)
        XCTAssertTrue(reset.showMoveHints)
        XCTAssertEqual(try store.load()?.showMoveHints, true)
    }

    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testViewModelAndViewMoveHintsToggleAndAccessibility() throws {
        let store = InMemoryPuzzleSettingsStore()
        let controller = PuzzleSettingsController(store: store)
        let viewModel = PuzzleSettingsViewModel(controller: controller)
        let view = PuzzleSettingsView(viewModel: viewModel)

        XCTAssertTrue(viewModel.settings.showMoveHints)
        XCTAssertEqual(view.moveHintsToggleAccessibilityLabel, "Move hints enabled")
        XCTAssertEqual(view.moveHintsToggleAccessibilityHint, "Hides suggested move direction hints")

        viewModel.toggleMoveHints()
        XCTAssertFalse(viewModel.settings.showMoveHints)
        XCTAssertNil(viewModel.lastSaveError)
        XCTAssertEqual(view.moveHintsToggleAccessibilityLabel, "Move hints disabled")
        XCTAssertEqual(view.moveHintsToggleAccessibilityHint, "Shows suggested move direction hints")
        XCTAssertEqual(try store.load()?.showMoveHints, false)

        let reloadedController = PuzzleSettingsController(store: store)
        let reloadedViewModel = PuzzleSettingsViewModel(controller: reloadedController)
        let reloadedView = PuzzleSettingsView(viewModel: reloadedViewModel)
        XCTAssertFalse(reloadedViewModel.settings.showMoveHints)
        XCTAssertEqual(reloadedView.moveHintsToggleAccessibilityLabel, "Move hints disabled")
        XCTAssertEqual(reloadedView.moveHintsToggleAccessibilityHint, "Shows suggested move direction hints")

        reloadedViewModel.send(.toggleMoveHints)
        XCTAssertTrue(reloadedViewModel.settings.showMoveHints)
        XCTAssertEqual(reloadedView.moveHintsToggleAccessibilityLabel, "Move hints enabled")
        XCTAssertEqual(reloadedView.moveHintsToggleAccessibilityHint, "Hides suggested move direction hints")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testResetDefaultsRestoresMoveHintsAccessibility() {
        let store = InMemoryPuzzleSettingsStore()
        let controller = PuzzleSettingsController(store: store)
        let viewModel = PuzzleSettingsViewModel(controller: controller)
        let view = PuzzleSettingsView(viewModel: viewModel)

        viewModel.send(.toggleMoveHints)
        XCTAssertEqual(view.moveHintsToggleAccessibilityLabel, "Move hints disabled")

        viewModel.send(.resetDefaults)
        XCTAssertTrue(viewModel.settings.showMoveHints)
        XCTAssertEqual(view.moveHintsToggleAccessibilityLabel, "Move hints enabled")
        XCTAssertEqual(view.moveHintsToggleAccessibilityHint, "Hides suggested move direction hints")
    }
    #endif
}
