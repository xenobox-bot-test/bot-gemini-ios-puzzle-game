import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameScreenSettingsEdgeCasesTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testThemePersistsAcrossScreenRecreationAndResetRestoresClassic() throws {
        let settingsStore = InMemoryPuzzleSettingsStore()
        let firstSettingsViewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: settingsStore)
        )
        let firstGameViewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(store: InMemoryGameStateStore(), generator: SeededGenerator(seed: 1301))
        )
        let firstScreen = PuzzleGameScreen(
            viewModel: firstGameViewModel,
            settingsViewModel: firstSettingsViewModel
        )

        firstSettingsViewModel.send(.selectTheme(.highContrast))
        XCTAssertEqual(firstScreen.activePalette, .forTheme(.highContrast))

        let reloadedSettingsViewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: settingsStore)
        )
        let secondGameViewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(store: InMemoryGameStateStore(), generator: SeededGenerator(seed: 1302))
        )
        let secondScreen = PuzzleGameScreen(
            viewModel: secondGameViewModel,
            settingsViewModel: reloadedSettingsViewModel
        )
        XCTAssertEqual(secondScreen.activePalette, .forTheme(.highContrast))

        reloadedSettingsViewModel.send(.resetDefaults)
        XCTAssertEqual(secondScreen.activePalette, .forTheme(.classic))
        XCTAssertEqual(try settingsStore.load(), .defaultSettings)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testInitialPresentedSettingsStateSurvivesRepeatedGameActionsAndToggles() {
        let gameStore = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 1303))
        let viewModel = PuzzleGameViewModel(coordinator: coordinator, isSettingsPresented: true)

        XCTAssertTrue(viewModel.isSettingsPresented)
        viewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertTrue(viewModel.isSettingsPresented)
        viewModel.send(.startNewGame)
        XCTAssertTrue(viewModel.isSettingsPresented)

        viewModel.toggleSettings()
        XCTAssertFalse(viewModel.isSettingsPresented)
        viewModel.toggleSettings()
        XCTAssertTrue(viewModel.isSettingsPresented)
        viewModel.setSettingsPresented(false)
        XCTAssertFalse(viewModel.isSettingsPresented)
        viewModel.setSettingsPresented(false)
        XCTAssertFalse(viewModel.isSettingsPresented)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testFileBackedSettingsStoreRestoresSelectedThemeInNewScreen() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-screen-settings-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileURL = tempDir.appendingPathComponent("settings.json")
        let store = FilePuzzleSettingsStore(fileURL: fileURL)

        let settingsViewModel = PuzzleSettingsViewModel(controller: PuzzleSettingsController(store: store))
        for theme in PuzzleTheme.allCases {
            settingsViewModel.send(.selectTheme(theme))
        }
        settingsViewModel.send(.selectTheme(.dark))

        let restoredStore = FilePuzzleSettingsStore(fileURL: fileURL)
        let restoredSettingsViewModel = PuzzleSettingsViewModel(controller: PuzzleSettingsController(store: restoredStore))
        let gameViewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(store: InMemoryGameStateStore(), generator: SeededGenerator(seed: 1304))
        )
        let screen = PuzzleGameScreen(viewModel: gameViewModel, settingsViewModel: restoredSettingsViewModel)

        XCTAssertEqual(screen.activePalette, .forTheme(.dark))
        XCTAssertNil(restoredSettingsViewModel.lastRestoreError)
        XCTAssertNil(restoredSettingsViewModel.lastSaveError)
    }
    #endif
}
