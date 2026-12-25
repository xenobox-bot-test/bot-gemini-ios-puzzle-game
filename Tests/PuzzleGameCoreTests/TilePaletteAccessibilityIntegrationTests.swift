import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class TilePaletteAccessibilityIntegrationTests: XCTestCase {
    func testViewModelTogglesPaletteFlagsAndResets() {
        let gameStore = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 801))
        let paletteStore = InMemoryTilePaletteAccessibilityStore()
        let paletteController = TilePaletteAccessibilityController(store: paletteStore)

        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            tilePaletteAccessibilityController: paletteController
        )

        viewModel.selectTilePaletteMode(.highContrast)
        viewModel.toggleBoldTileLabels()
        viewModel.toggleReducedTileMotion()

        XCTAssertEqual(viewModel.tilePaletteAccessibilitySnapshot?.paletteMode, .highContrast)
        XCTAssertEqual(viewModel.tilePaletteAccessibilitySnapshot?.usesBoldLabels, true)
        XCTAssertEqual(viewModel.tilePaletteAccessibilitySnapshot?.reducesMotion, true)
        XCTAssertNil(viewModel.lastTilePaletteAccessibilityError)

        let rootView = PuzzleGameScreen(viewModel: viewModel).makeRootView()
        XCTAssertTrue(rootView.shouldShowTilePaletteAccessibilityCard)
        XCTAssertFalse(rootView.shouldShowTilePaletteAccessibilityError)

        viewModel.resetTilePaletteAccessibility()
        XCTAssertEqual(viewModel.tilePaletteAccessibilitySnapshot?.isDefault, true)
    }


    func testThemePaletteAppliesAccessibilityModesToTileStyles() {
        let basePalette = PuzzleThemePalette.forTheme(.classic)
        let standard = basePalette.tileStyle(for: 8, accessibilityMode: .standard)
        let deuteranopia = basePalette.tileStyle(for: 8, accessibilityMode: .deuteranopia)
        let protanopia = basePalette.tileStyle(for: 8, accessibilityMode: .protanopia)
        let tritanopia = basePalette.tileStyle(for: 8, accessibilityMode: .tritanopia)

        XCTAssertEqual(standard, basePalette.tileStyle(for: 8))
        XCTAssertNotEqual(deuteranopia.background, standard.background)
        XCTAssertNotEqual(protanopia.background, standard.background)
        XCTAssertNotEqual(tritanopia.background, standard.background)
    }


    func testBoardAndTileCellViewApplyAccessibilityMode() {
        let palette = PuzzleThemePalette.forTheme(.classic)
        let standardCell = TileCellView(value: 16, palette: palette, accessibilityMode: .standard)
        let deuteranopiaCell = TileCellView(value: 16, palette: palette, accessibilityMode: .deuteranopia)
        let highContrastCell = TileCellView(value: 16, palette: palette, accessibilityMode: .highContrast)

        XCTAssertNotEqual(deuteranopiaCell.style.background, standardCell.style.background)
        XCTAssertNotEqual(highContrastCell.style.background, standardCell.style.background)

        let board = GameBoard(size: 4)
        let boardView = PuzzleBoardView(
            board: board,
            palette: palette,
            accessibilityMode: .protanopia,
            onRestart: {}
        )
        XCTAssertEqual(boardView.accessibilityMode, .protanopia)
    }

    func testHighContrastAccessibilityModeUpdatesEmptyTileAndBoardPalette() {
        let classic = PuzzleThemePalette.forTheme(.classic)
        let highContrast = PuzzleThemePalette.forTheme(.highContrast)

        let emptyClassic = classic.tileStyle(for: 0, accessibilityMode: .standard)
        let emptyHighContrast = classic.tileStyle(for: 0, accessibilityMode: .highContrast)
        XCTAssertTrue(emptyHighContrast.isEmpty)
        XCTAssertEqual(emptyHighContrast, highContrast.tileStyle(for: 0))
        XCTAssertNotEqual(emptyHighContrast.background, emptyClassic.background)

        let emptyCell = TileCellView(value: 0, palette: classic, accessibilityMode: .highContrast)
        XCTAssertEqual(emptyCell.style.background, highContrast.emptyTileBackground)

        XCTAssertEqual(classic.resolvedPalette(for: .highContrast), highContrast)
        XCTAssertEqual(classic.resolvedPalette(for: .standard), classic)
        XCTAssertEqual(classic.resolvedPalette(for: .deuteranopia), classic)
    }

    func testSettingsPreviewTilesApplyAccessibilityMode() {
        let controller = PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        let settingsViewModel = PuzzleSettingsViewModel(controller: controller)
        let standardView = PuzzleSettingsView(viewModel: settingsViewModel)
        XCTAssertEqual(standardView.accessibilityMode, .standard)
        XCTAssertEqual(standardView.previewTileStyle(for: 8), standardView.activePalette.tileStyle(for: 8))

        for mode in [TilePaletteMode.deuteranopia, .protanopia, .tritanopia, .highContrast] {
            let view = PuzzleSettingsView(viewModel: settingsViewModel, accessibilityMode: mode)
            XCTAssertEqual(view.previewTileStyle(for: 8), view.activePalette.tileStyle(for: 8, accessibilityMode: mode))
            XCTAssertNotEqual(view.previewTileStyle(for: 8).background, standardView.previewTileStyle(for: 8).background)
            XCTAssertEqual(view.themePreviewAccessibilityLabel, "Theme preview: classic, \(mode.rawValue)")
        }

        XCTAssertEqual(standardView.themePreviewAccessibilityLabel, "Theme preview: classic")
        XCTAssertEqual(standardView.previewBoardBackground, PuzzleThemePalette.forTheme(.classic).boardBackground)

        let highContrastView = PuzzleSettingsView(viewModel: settingsViewModel, accessibilityMode: .highContrast)
        XCTAssertEqual(highContrastView.previewBoardBackground, PuzzleThemePalette.forTheme(.highContrast).boardBackground)
        XCTAssertNotEqual(highContrastView.previewBoardBackground, standardView.previewBoardBackground)
    }

    func testFileBackedAssemblyPersistsPaletteAndRecoversFromCorruptedStore() {
        let suiteName = "TilePaletteAccessibilityIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-palette-a11y-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let key = "test.tile_palette_accessibility.v1"
        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 802),
            userDefaults: defaults,
            tilePaletteAccessibilityKey: key
        )
        firstAssembly.selectTilePaletteMode(.deuteranopia)
        firstAssembly.toggleBoldTileLabels()

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 802),
            userDefaults: defaults,
            tilePaletteAccessibilityKey: key
        )
        XCTAssertEqual(secondAssembly.tilePaletteAccessibilitySnapshot?.paletteMode, .deuteranopia)
        XCTAssertEqual(secondAssembly.tilePaletteAccessibilitySnapshot?.usesBoldLabels, true)

        secondAssembly.resetAllPlayerProgress()
        XCTAssertEqual(secondAssembly.tilePaletteAccessibilitySnapshot?.isDefault, true)

        defaults.set(Data("corrupted".utf8), forKey: key)
        let brokenAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 802),
            userDefaults: defaults,
            tilePaletteAccessibilityKey: key
        )
        XCTAssertEqual(brokenAssembly.lastTilePaletteAccessibilityError, .corruptedData)

        let brokenRootView = brokenAssembly.makeScreen().makeRootView()
        XCTAssertTrue(brokenRootView.shouldShowTilePaletteAccessibilityError)

        brokenAssembly.resetTilePaletteAccessibility()
        XCTAssertNil(brokenAssembly.lastTilePaletteAccessibilityError)
    }
}
#endif
