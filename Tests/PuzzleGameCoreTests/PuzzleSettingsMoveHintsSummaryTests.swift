import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleSettingsMoveHintsSummaryTests: XCTestCase {
    func testSettingsSummaryIncludingMoveHintsTracksToggleAndReset() {
        let viewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        )
        let view = PuzzleSettingsView(viewModel: viewModel)

        XCTAssertEqual(
            view.settingsAccessibilitySummaryIncludingMoveHints,
            "Sound enabled, Haptics enabled, Reduced motion disabled, Theme: classic, Move hints enabled"
        )

        viewModel.toggleMoveHints()
        XCTAssertEqual(
            view.settingsAccessibilitySummaryIncludingMoveHints,
            "Sound enabled, Haptics enabled, Reduced motion disabled, Theme: classic, Move hints disabled"
        )

        viewModel.send(.resetDefaults)
        XCTAssertEqual(
            view.settingsAccessibilitySummaryIncludingMoveHints,
            "Sound enabled, Haptics enabled, Reduced motion disabled, Theme: classic, Move hints enabled"
        )
    }

    func testSettingsSummaryIncludingMoveHintsCombinesWithOtherSettings() {
        let viewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        )
        let view = PuzzleSettingsView(viewModel: viewModel)

        viewModel.send(.toggleSound)
        viewModel.send(.toggleReducedMotion)
        viewModel.send(.selectTheme(.dark))
        viewModel.toggleMoveHints()

        XCTAssertEqual(
            view.settingsAccessibilitySummaryIncludingMoveHints,
            "Sound disabled, Haptics enabled, Reduced motion enabled, Theme: dark, Move hints disabled"
        )
        XCTAssertTrue(
            view.settingsAccessibilitySummaryIncludingMoveHints.hasPrefix(view.settingsAccessibilitySummary)
        )
    }
}
#endif
