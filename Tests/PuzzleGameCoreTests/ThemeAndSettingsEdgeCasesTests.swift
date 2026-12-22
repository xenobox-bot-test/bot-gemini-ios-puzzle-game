import Foundation
import XCTest
@testable import PuzzleGameCore

private final class GenericFailingSettingsStore: PuzzleSettingsStore {
    let error: Error
    var saved: PuzzleSettings?

    init(error: Error) {
        self.error = error
    }

    func save(_ settings: PuzzleSettings) throws {
        saved = settings
    }

    func load() throws -> PuzzleSettings? {
        throw error
    }

    func clear() throws {
        saved = nil
    }
}

final class ThemeAndSettingsEdgeCasesTests: XCTestCase {
    func testNonPositiveValuesMapToEmptyTileStyleAcrossAllThemes() {
        for theme in PuzzleTheme.allCases {
            let palette = PuzzleThemePalette.forTheme(theme)
            for value in [-16, -2, 0] {
                let style = palette.tileStyle(for: value)
                XCTAssertTrue(style.isEmpty)
                XCTAssertEqual(style.value, 0)
                XCTAssertEqual(style.displayText, "")
                XCTAssertEqual(style.fontScale, .regular)
            }
        }
    }

    func testLargeTileValuesUseFallbackBackgroundAndMicroScaleAcrossThemes() {
        for theme in PuzzleTheme.allCases {
            let palette = PuzzleThemePalette.forTheme(theme)
            let tile65536 = palette.tileStyle(for: 65_536)
            let tile131072 = palette.tileStyle(for: 131_072)
            XCTAssertFalse(tile65536.isEmpty)
            XCTAssertEqual(tile65536.displayText, "65536")
            XCTAssertEqual(tile65536.fontScale, .micro)
            XCTAssertEqual(tile131072.displayText, "131072")
            XCTAssertEqual(tile131072.fontScale, .micro)
            if theme == .highContrast || theme == .dark {
                XCTAssertEqual(tile65536.background, tile131072.background)
            }
        }
    }

    func testHighContrastAndDarkProvideDistinctColorsForCoreTileValues() {
        let values = [2, 4, 8, 16, 32, 64, 128]
        for theme in [PuzzleTheme.highContrast, PuzzleTheme.dark] {
            let palette = PuzzleThemePalette.forTheme(theme)
            let backgrounds = values.map { value -> String in
                let bg = palette.tileStyle(for: value).background
                return "\(bg.red)-\(bg.green)-\(bg.blue)"
            }
            XCTAssertEqual(Set(backgrounds).count, values.count)
        }
    }

    func testHighContrastForegroundSwitchesAfterFourWhileDarkUsesPrimaryText() {
        let highContrast = PuzzleThemePalette.forTheme(.highContrast)
        XCTAssertEqual(highContrast.tileStyle(for: 2).foreground, highContrast.secondaryText)
        XCTAssertEqual(highContrast.tileStyle(for: 4).foreground, highContrast.secondaryText)
        for value in [8, 16, 32, 64, 128, 2048] {
            XCTAssertEqual(highContrast.tileStyle(for: value).foreground, highContrast.primaryText)
        }

        let dark = PuzzleThemePalette.forTheme(.dark)
        for value in [2, 4, 8, 16, 32, 64, 128, 2048] {
            XCTAssertEqual(dark.tileStyle(for: value).foreground, dark.primaryText)
        }
    }

    func testControllerRepeatedTogglesAndThemeCyclePersistThenReset() throws {
        let store = InMemoryPuzzleSettingsStore()
        let controller = PuzzleSettingsController(store: store)
        let initial = controller.settings

        _ = controller.dispatch(.toggleSound)
        XCTAssertEqual(try store.load()?.soundEnabled, !initial.soundEnabled)
        _ = controller.dispatch(.toggleSound)
        XCTAssertEqual(try store.load()?.soundEnabled, initial.soundEnabled)

        _ = controller.dispatch(.toggleHaptics)
        XCTAssertEqual(try store.load()?.hapticsEnabled, !initial.hapticsEnabled)
        _ = controller.dispatch(.toggleHaptics)
        XCTAssertEqual(try store.load()?.hapticsEnabled, initial.hapticsEnabled)

        _ = controller.dispatch(.toggleReducedMotion)
        XCTAssertEqual(try store.load()?.reducedMotion, !initial.reducedMotion)
        _ = controller.dispatch(.toggleReducedMotion)
        XCTAssertEqual(try store.load()?.reducedMotion, initial.reducedMotion)

        for theme in PuzzleTheme.allCases {
            _ = controller.dispatch(.selectTheme(theme))
            XCTAssertEqual(controller.settings.theme, theme)
            XCTAssertEqual(try store.load()?.theme, theme)
        }

        _ = controller.dispatch(.resetDefaults)
        XCTAssertEqual(controller.settings, .defaultSettings)
        XCTAssertEqual(try store.load(), .defaultSettings)
        XCTAssertNil(controller.lastSaveError)
    }

    func testControllerMapsGenericLoadErrorToCorruptedDataFallback() {
        let store = GenericFailingSettingsStore(error: NSError(domain: "TestError", code: 42))
        let controller = PuzzleSettingsController(store: store)
        XCTAssertEqual(controller.settings, .defaultSettings)
        XCTAssertEqual(controller.lastRestoreError, .corruptedData)
        XCTAssertNil(controller.lastSaveError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileCellViewHandlesEmptyAndLargeValuesAcrossAllThemes() {
        for theme in PuzzleTheme.allCases {
            let palette = PuzzleThemePalette.forTheme(theme)
            let emptyCell = TileCellView(value: 0, palette: palette)
            XCTAssertEqual(emptyCell.style, palette.tileStyle(for: 0))
            let largeCell = TileCellView(value: 131_072, palette: palette)
            XCTAssertEqual(largeCell.style, palette.tileStyle(for: 131_072))
        }
    }
    #endif
}
