import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenMoveHintSummaryEdgeCasesTests: XCTestCase {
    func testFileStoreReloadPreservesMoveHintsStateInScreenSummary() {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("screen-summary-move-hints-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let fileURL = directory.appendingPathComponent("settings.json")

        let firstSettingsVM = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: FilePuzzleSettingsStore(fileURL: fileURL))
        )
        firstSettingsVM.toggleMoveHints()

        let reloadedSettingsVM = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: FilePuzzleSettingsStore(fileURL: fileURL))
        )
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: InMemoryGameStateStore(),
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 91)
            )
        )
        let screen = PuzzleGameScreen(viewModel: viewModel, settingsViewModel: reloadedSettingsVM)

        XCTAssertTrue(screen.screenAccessibilitySummary.contains("Move hints disabled"))
        XCTAssertFalse(screen.screenAccessibilitySummary.contains("Move hints enabled"))
    }

    func testDailyChallengeTransitionPreservesMoveHintsStateInScreenSummary() {
        let referenceDate = Date(timeIntervalSince1970: 1_797_724_800)
        let assembly = PuzzleGameAppAssembly(
            gameStore: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 97)
        )
        let screen = assembly.makeScreen(dailyReferenceDate: referenceDate)

        assembly.settingsViewModel.toggleMoveHints()
        XCTAssertTrue(screen.screenAccessibilitySummary.hasPrefix("Standard,"))
        XCTAssertTrue(screen.screenAccessibilitySummary.contains("Move hints disabled"))

        screen.triggerDailyChallengeAction()
        XCTAssertTrue(screen.screenAccessibilitySummary.hasPrefix("Daily,"))
        XCTAssertTrue(screen.screenAccessibilitySummary.contains("Move hints disabled"))
    }

    func testDeadlockedBoardAndUnrelatedSettingsPreserveMoveHintsDisabledSummary() {
        let deadlockedBoard = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 64
        )
        let gameStore = InMemoryGameStateStore()
        try? gameStore.save(GameSession(board: deadlockedBoard, bestScore: 64))
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: gameStore,
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 101)
            )
        )
        let settingsViewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        )
        let screen = PuzzleGameScreen(viewModel: viewModel, settingsViewModel: settingsViewModel)

        settingsViewModel.toggleMoveHints()
        settingsViewModel.send(.toggleSound)
        settingsViewModel.send(.toggleHaptics)
        settingsViewModel.send(.toggleReducedMotion)
        for theme in PuzzleTheme.allCases {
            settingsViewModel.send(.selectTheme(theme))
            let summary = screen.screenAccessibilitySummary
            XCTAssertTrue(summary.contains("Theme \(theme.rawValue)"))
            XCTAssertTrue(summary.contains("Move hints disabled"))
            XCTAssertFalse(summary.contains("Move hints enabled"))
        }
    }
}
#endif
