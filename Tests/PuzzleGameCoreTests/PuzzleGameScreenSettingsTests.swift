import XCTest
@testable import PuzzleGameCore

final class PuzzleGameScreenSettingsTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testViewModelTogglesAndSetsSettingsPresentationState() {
        let store = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 1201))
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        var transitions: [Bool] = []
        let cancellable = viewModel.$isSettingsPresented.sink { isPresented in
            transitions.append(isPresented)
        }
        defer { cancellable.cancel() }

        XCTAssertFalse(viewModel.isSettingsPresented)
        viewModel.toggleSettings()
        XCTAssertTrue(viewModel.isSettingsPresented)
        viewModel.toggleSettings()
        XCTAssertFalse(viewModel.isSettingsPresented)
        viewModel.setSettingsPresented(true)
        XCTAssertTrue(viewModel.isSettingsPresented)
        viewModel.setSettingsPresented(false)
        XCTAssertFalse(viewModel.isSettingsPresented)
        XCTAssertEqual(transitions, [false, true, false, true, false])
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testScreenActivePaletteTracksLiveThemeSelectionAndReset() throws {
        let gameStore = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 1202))
        let gameViewModel = PuzzleGameViewModel(coordinator: coordinator)

        let settingsStore = InMemoryPuzzleSettingsStore()
        let settingsController = PuzzleSettingsController(store: settingsStore)
        let settingsViewModel = PuzzleSettingsViewModel(controller: settingsController)

        let screen = PuzzleGameScreen(viewModel: gameViewModel, settingsViewModel: settingsViewModel)
        XCTAssertEqual(screen.activePalette, .forTheme(.classic))

        settingsViewModel.send(.selectTheme(.dark))
        XCTAssertEqual(screen.activePalette, .forTheme(.dark))
        XCTAssertEqual(try settingsStore.load()?.theme, .dark)

        settingsViewModel.send(.selectTheme(.highContrast))
        XCTAssertEqual(screen.activePalette, .forTheme(.highContrast))
        XCTAssertEqual(try settingsStore.load()?.theme, .highContrast)

        settingsViewModel.send(.resetDefaults)
        XCTAssertEqual(screen.activePalette, .forTheme(.classic))
        XCTAssertEqual(try settingsStore.load(), .defaultSettings)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testScreenDefaultsToClassicPaletteWithoutExplicitSettingsViewModel() {
        let gameStore = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 1203))
        let gameViewModel = PuzzleGameViewModel(coordinator: coordinator)
        let screen = PuzzleGameScreen(viewModel: gameViewModel)
        XCTAssertEqual(screen.activePalette, .forTheme(.classic))
    }
    #endif
}
