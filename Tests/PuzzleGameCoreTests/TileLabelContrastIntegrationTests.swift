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

    func testContrastBadgeAndVoiceOverSummariesUpdateImmediately() {
        let classic = PuzzleThemePalette.forTheme(.classic)
        let board = GameBoard(cells: [
            [2, 4, 8, 16],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        let aaBoostOn = TileLabelContrastPreference(standard: .aa, autoBoostLowContrast: true)
        let aaaBoostOff = TileLabelContrastPreference(standard: .aaa, autoBoostLowContrast: false)
        let swipeLow = SwipeSensitivitySnapshot(preset: .low, allowDiagonalTolerance: false)
        let swipeHigh = SwipeSensitivitySnapshot(preset: .high, allowDiagonalTolerance: true)

        let boardViewOn = PuzzleBoardView(
            board: board,
            palette: classic,
            accessibilityMode: .deuteranopia,
            contrastPreference: aaBoostOn,
            swipeSensitivitySnapshot: swipeLow,
            onRestart: {}
        )
        let boardViewOff = PuzzleBoardView(
            board: board,
            palette: classic,
            accessibilityMode: .deuteranopia,
            contrastPreference: aaaBoostOff,
            swipeSensitivitySnapshot: swipeHigh,
            onRestart: {}
        )

        guard let ratioOn = boardViewOn.measuredMinimumContrastRatio,
              let ratioOff = boardViewOff.measuredMinimumContrastRatio else {
            XCTFail("Expected non-nil measured minimum contrast ratio")
            return
        }
        XCTAssertGreaterThanOrEqual(ratioOn, TileContrastStandard.aa.minimumRatio)
        XCTAssertNotEqual(boardViewOn.accessibilityHint, boardViewOff.accessibilityHint)
        XCTAssertTrue(boardViewOn.accessibilityHint.contains("boost on"))
        XCTAssertTrue(boardViewOn.accessibilityHint.contains(String(format: "%.1f:1", ratioOn)))
        XCTAssertTrue(boardViewOn.accessibilityHint.contains("Gentle"))
        XCTAssertTrue(boardViewOn.accessibilityHint.contains("diagonal off"))
        XCTAssertTrue(boardViewOff.accessibilityHint.contains("boost off"))
        XCTAssertTrue(boardViewOff.accessibilityHint.contains(String(format: "%.1f:1", ratioOff)))
        XCTAssertTrue(boardViewOff.accessibilityHint.contains("Responsive"))
        XCTAssertTrue(boardViewOff.accessibilityHint.contains("diagonal on"))

        let badgeOn = TileLabelContrastBadgeView(preference: aaBoostOn, measuredMinRatio: ratioOn)
        let badgeOff = TileLabelContrastBadgeView(preference: aaaBoostOff, measuredMinRatio: ratioOff)
        XCTAssertTrue(badgeOn.badgeText.contains("Boost On · \(String(format: "%.1f", ratioOn)):1"))
        XCTAssertTrue(badgeOff.badgeText.contains("Boost Off · \(String(format: "%.1f", ratioOff)):1"))
        XCTAssertTrue(badgeOn.accessibilityHint.contains("automatically boosted"))
        XCTAssertTrue(badgeOff.accessibilityHint.contains("not automatically boosted"))

        let controller = PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        let settingsViewModel = PuzzleSettingsViewModel(controller: controller)
        let settingsOn = PuzzleSettingsView(
            viewModel: settingsViewModel,
            accessibilityMode: .deuteranopia,
            contrastPreference: aaBoostOn,
            swipeSensitivitySnapshot: swipeLow
        )
        let settingsOff = PuzzleSettingsView(
            viewModel: settingsViewModel,
            accessibilityMode: .deuteranopia,
            contrastPreference: aaaBoostOff,
            swipeSensitivitySnapshot: swipeHigh
        )

        guard let previewRatioOn = settingsOn.previewMinimumContrastRatio else {
            XCTFail("Expected non-nil preview minimum contrast ratio")
            return
        }
        XCTAssertTrue(settingsOn.themePreviewAccessibilityLabel.contains("min contrast \(String(format: "%.1f", previewRatioOn)):1"))
        XCTAssertEqual(settingsOn.swipeSensitivityAccessibilitySummary, "Swipe: Gentle, 36pt, diagonal off")
        XCTAssertEqual(settingsOff.swipeSensitivityAccessibilitySummary, "Swipe: Responsive, 14pt, diagonal on")
    }

    func testSharedContrastAuditWarningAndRootViewRatio() {
        let board = GameBoard(cells: [
            [2, 4, 8, 16],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        let classic = PuzzleThemePalette.forTheme(.classic)
        let aaaBoostOff = TileLabelContrastPreference(standard: .aaa, autoBoostLowContrast: false)
        let aaBoostOn = TileLabelContrastPreference(standard: .aa, autoBoostLowContrast: true)

        let auditOff = TileLabelContrastAdvisor.audit(
            values: board.cells.flatMap { $0 },
            palette: classic,
            accessibilityMode: .deuteranopia,
            preference: aaaBoostOff
        )
        let auditOn = TileLabelContrastAdvisor.audit(
            values: board.cells.flatMap { $0 },
            palette: classic,
            accessibilityMode: .deuteranopia,
            preference: aaBoostOn
        )
        XCTAssertTrue(auditOff.isBelowThreshold)
        XCTAssertFalse(auditOff.failingTileValues.isEmpty)
        XCTAssertFalse(auditOn.isBelowThreshold)
        XCTAssertTrue(auditOn.failingTileValues.isEmpty)

        let state = PuzzleRootState.from(session: GameSession(board: board))
        let rootViewOff = PuzzleRootView(
            state: state,
            palette: classic,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            tilePaletteAccessibilitySnapshot: TilePaletteAccessibilitySnapshot(paletteMode: .deuteranopia),
            tileLabelContrastPreference: aaaBoostOff
        )
        let rootViewOn = PuzzleRootView(
            state: state,
            palette: classic,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            tilePaletteAccessibilitySnapshot: TilePaletteAccessibilitySnapshot(paletteMode: .deuteranopia),
            tileLabelContrastPreference: aaBoostOn
        )
        XCTAssertEqual(rootViewOff.boardMinimumContrastRatio, auditOff.minimumRatio)
        XCTAssertEqual(rootViewOff.isBoardBelowContrastThreshold, true)
        XCTAssertEqual(rootViewOff.failingBoardContrastTileValues, auditOff.failingTileValues)
        XCTAssertEqual(rootViewOn.boardMinimumContrastRatio, auditOn.minimumRatio)
        XCTAssertEqual(rootViewOn.isBoardBelowContrastThreshold, false)
        XCTAssertTrue(rootViewOn.failingBoardContrastTileValues.isEmpty)

        let boardViewOff = PuzzleBoardView(
            board: board,
            palette: classic,
            accessibilityMode: .deuteranopia,
            contrastPreference: aaaBoostOff,
            onRestart: {}
        )
        XCTAssertEqual(boardViewOff.measuredMinimumContrastRatio, rootViewOff.boardMinimumContrastRatio)
        XCTAssertTrue(boardViewOff.isBelowContrastThreshold)
        XCTAssertTrue(boardViewOff.accessibilityHint.contains("low contrast on"))

        let badgeOff = TileLabelContrastBadgeView(
            preference: aaaBoostOff,
            measuredMinRatio: auditOff.minimumRatio,
            isBelowThreshold: auditOff.isBelowThreshold,
            failingTileValues: auditOff.failingTileValues
        )
        XCTAssertTrue(badgeOff.badgeText.contains("Low contrast"))
        XCTAssertTrue(badgeOff.accessibilityHint.contains("Low contrast on tiles"))

        let controller = PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        let settingsViewModel = PuzzleSettingsViewModel(controller: controller)
        let settingsOff = PuzzleSettingsView(
            viewModel: settingsViewModel,
            accessibilityMode: .deuteranopia,
            contrastPreference: aaaBoostOff
        )
        if settingsOff.isPreviewBelowContrastThreshold {
            XCTAssertTrue(settingsOff.themePreviewAccessibilityLabel.contains("low contrast on"))
        }
    }
}
#endif
