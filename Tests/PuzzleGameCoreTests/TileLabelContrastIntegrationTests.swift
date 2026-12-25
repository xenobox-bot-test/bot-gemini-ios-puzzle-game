import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class TileLabelContrastIntegrationTests: XCTestCase {
    func testFileBackedAssemblyAndSettingsViewIntegrateContrastAdvisor() {
        let suiteName = "TileLabelContrastIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-contrast-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let key = "test.tile_label_contrast.integration.v1"
        let first = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 902),
            userDefaults: defaults,
            tileLabelContrastKey: key
        )
        first.selectTileContrastStandard(.aaa)
        first.toggleTileContrastAutoBoost()

        let second = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 902),
            userDefaults: defaults,
            tileLabelContrastKey: key
        )
        XCTAssertEqual(second.tileLabelContrastPreference?.standard, .aaa)
        XCTAssertEqual(second.tileLabelContrastPreference?.autoBoostLowContrast, false)

        let rootView = second.makeScreen().makeRootView()
        XCTAssertTrue(rootView.shouldShowTileLabelContrastBadge)

        let settingsView = PuzzleSettingsView(
            viewModel: second.settingsViewModel,
            accessibilityMode: .deuteranopia,
            contrastPreference: TileLabelContrastPreference(standard: .aa, autoBoostLowContrast: true)
        )
        let style = settingsView.previewTileStyle(for: 8)
        XCTAssertGreaterThanOrEqual(
            TileLabelContrastAdvisor.contrastRatio(foreground: style.foreground, background: style.background),
            TileContrastStandard.aa.minimumRatio
        )

        second.resetAllPlayerProgress()
        XCTAssertEqual(second.tileLabelContrastPreference, TileLabelContrastPreference())

        defaults.set(Data("corrupted".utf8), forKey: key)
        let broken = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 902),
            userDefaults: defaults,
            tileLabelContrastKey: key
        )
        XCTAssertEqual(broken.lastTileLabelContrastError, .corruptedData)

        broken.resetTileLabelContrast()
        XCTAssertNil(broken.lastTileLabelContrastError)
    }

    func testSettingsViewInteractiveContrastAndDiagonalControls() {
        let controller = PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        let settingsViewModel = PuzzleSettingsViewModel(controller: controller)
        var selectedStandard: TileContrastStandard?
        var autoBoostToggled = false
        var diagonalToggled = false

        let view = PuzzleSettingsView(
            viewModel: settingsViewModel,
            contrastPreference: TileLabelContrastPreference(standard: .aaa, autoBoostLowContrast: false),
            onSelectContrastStandard: { selectedStandard = $0 },
            onToggleContrastAutoBoost: { autoBoostToggled = true },
            swipeSensitivitySnapshot: SwipeSensitivitySnapshot(preset: .balanced, allowDiagonalTolerance: false),
            onToggleSwipeDiagonalTolerance: { diagonalToggled = true }
        )

        XCTAssertEqual(view.contrastStandardAccessibilityLabel, "Contrast standard: WCAG AAA (7.0:1)")
        XCTAssertEqual(view.contrastAutoBoostAccessibilityLabel, "Auto contrast boost disabled")
        XCTAssertEqual(view.swipeDiagonalToleranceAccessibilityLabel, "Diagonal swipe tolerance disabled")

        view.onSelectContrastStandard?(.aa)
        view.onToggleContrastAutoBoost?()
        view.onToggleSwipeDiagonalTolerance?()

        XCTAssertEqual(selectedStandard, .aa)
        XCTAssertTrue(autoBoostToggled)
        XCTAssertTrue(diagonalToggled)
    }

    func testBoardAndTileCellViewApplyContrastAutoBoost() {
        let classic = PuzzleThemePalette.forTheme(.classic)
        let preference = TileLabelContrastPreference(standard: .aa, autoBoostLowContrast: true)
        let boostedCell = TileCellView(
            value: 8,
            palette: classic,
            accessibilityMode: .deuteranopia,
            contrastPreference: preference
        )
        XCTAssertGreaterThanOrEqual(
            TileLabelContrastAdvisor.contrastRatio(
                foreground: boostedCell.style.foreground,
                background: boostedCell.style.background
            ),
            TileContrastStandard.aa.minimumRatio
        )

        let boardView = PuzzleBoardView(
            board: GameBoard(size: 4),
            palette: classic,
            accessibilityMode: .deuteranopia,
            contrastPreference: preference,
            onRestart: {}
        )
        XCTAssertEqual(boardView.contrastPreference, preference)
    }
}
#endif
