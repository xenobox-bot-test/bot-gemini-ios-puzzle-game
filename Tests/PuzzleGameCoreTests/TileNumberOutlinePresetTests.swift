import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileNumberOutlinePresetTests: XCTestCase {
    func testSnapshotStrokeGuardsAndStatusLabels() {
        let defaultSnapshot = TileNumberOutlinePresetSnapshot()
        XCTAssertEqual(defaultSnapshot.width, .thin)
        XCTAssertTrue(defaultSnapshot.highContrastOnly)
        XCTAssertFalse(defaultSnapshot.darkModeBoost)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.effectiveStrokePoints(isHighContrast: false, isDarkMode: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveStrokePoints(isHighContrast: true, isDarkMode: false), 0.75, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Thin (high-contrast-only)")

        let none = TileNumberOutlinePresetSnapshot(
            width: .none,
            highContrastOnly: true,
            darkModeBoost: true
        )
        XCTAssertFalse(none.isEnabled)
        XCTAssertEqual(none.effectiveStrokePoints(isHighContrast: true, isDarkMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(none.statusLabel, "None")

        let thickBoosted = TileNumberOutlinePresetSnapshot(
            width: .thick,
            highContrastOnly: false,
            darkModeBoost: true
        )
        XCTAssertEqual(thickBoosted.effectiveStrokePoints(isHighContrast: false, isDarkMode: false), 2.0, accuracy: 0.0001)
        XCTAssertEqual(thickBoosted.effectiveStrokePoints(isHighContrast: false, isDarkMode: true), 2.5, accuracy: 0.0001)
        XCTAssertEqual(thickBoosted.statusLabel, "Thick (dark-boost)")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = TileNumberOutlinePresetController()
        XCTAssertFalse(controller.selectWidth(.thin))
        XCTAssertFalse(controller.setHighContrastOnly(true))
        XCTAssertFalse(controller.setDarkModeBoost(false))

        XCTAssertTrue(controller.selectWidth(.medium))
        XCTAssertTrue(controller.setDarkModeBoost(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Medium (high-contrast-only, dark-boost)")

        XCTAssertTrue(controller.selectWidth(.none))
        XCTAssertFalse(controller.setHighContrastOnly(false))
        XCTAssertFalse(controller.setDarkModeBoost(false))
        XCTAssertTrue(controller.snapshot.highContrastOnly)
        XCTAssertTrue(controller.snapshot.darkModeBoost)

        XCTAssertTrue(controller.selectWidth(.thick))
        XCTAssertTrue(controller.setHighContrastOnly(false))
        XCTAssertFalse(controller.snapshot.highContrastOnly)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileNumberOutlinePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_number_outline_preset.v1"

        let store = UserDefaultsTileNumberOutlinePresetStore(userDefaults: defaults, key: key)
        let controller = TileNumberOutlinePresetController(store: store)
        XCTAssertTrue(controller.selectWidth(.thick))
        XCTAssertTrue(controller.setHighContrastOnly(false))

        let reloaded = TileNumberOutlinePresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.width, .thick)
        XCTAssertFalse(reloaded.snapshot.highContrastOnly)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = TileNumberOutlinePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectWidth(.none))
        XCTAssertFalse(corrupted.setHighContrastOnly(true))
        XCTAssertFalse(corrupted.setDarkModeBoost(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileNumberOutlinePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTileNumberOutlinePresetStore: TileNumberOutlinePresetStore {
            private(set) var clearCount = 0
            private let snapshot = TileNumberOutlinePresetSnapshot()

            func load() throws -> TileNumberOutlinePresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TileNumberOutlinePresetSnapshot) throws {
                throw TileNumberOutlinePresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTileNumberOutlinePresetStore()
        let controller = TileNumberOutlinePresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectWidth(.medium))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TileNumberOutlinePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let noneCard = TileNumberOutlinePresetCardView(
            snapshot: TileNumberOutlinePresetSnapshot(width: .none, highContrastOnly: true, darkModeBoost: true)
        )
        XCTAssertEqual(noneCard.visualState, .off)
        XCTAssertEqual(noneCard.highContrastButtonLabel, "High Contrast Only: Disabled")
        XCTAssertEqual(noneCard.darkBoostButtonLabel, "Dark Boost: Disabled")
        XCTAssertEqual(noneCard.accessibilitySummary, "Tile number outline: None")
        _ = noneCard.body

        let thinCard = TileNumberOutlinePresetCardView(
            snapshot: TileNumberOutlinePresetSnapshot(width: .thin, highContrastOnly: true, darkModeBoost: false)
        )
        XCTAssertEqual(thinCard.visualState, .light)
        XCTAssertEqual(thinCard.highContrastButtonLabel, "High Contrast Only: On")
        XCTAssertEqual(thinCard.darkBoostButtonLabel, "Dark Boost: Off")
        _ = thinCard.body

        var selectedWidth: TileNumberOutlineWidth?
        var toggledContrast = false
        var toggledBoost = false
        let thickCard = TileNumberOutlinePresetCardView(
            snapshot: TileNumberOutlinePresetSnapshot(width: .thick, highContrastOnly: true, darkModeBoost: true),
            onSelectWidth: { selectedWidth = $0 },
            onToggleHighContrastOnly: { toggledContrast = true },
            onToggleDarkModeBoost: { toggledBoost = true }
        )
        XCTAssertEqual(thickCard.visualState, .strong)
        XCTAssertEqual(thickCard.highContrastButtonLabel, "High Contrast Only: On")
        XCTAssertEqual(thickCard.darkBoostButtonLabel, "Dark Boost: On")
        XCTAssertTrue(thickCard.accessibilitySummary.contains("Enabled in high contrast mode only"))
        XCTAssertTrue(thickCard.accessibilitySummary.contains("Boosted in dark mode"))
        thickCard.onSelectWidth?(.medium)
        thickCard.onToggleHighContrastOnly?()
        thickCard.onToggleDarkModeBoost?()
        XCTAssertEqual(selectedWidth, .medium)
        XCTAssertTrue(toggledContrast)
        XCTAssertTrue(toggledBoost)
        _ = thickCard.body

        var didReset = false
        let errorBanner = TileNumberOutlinePresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
