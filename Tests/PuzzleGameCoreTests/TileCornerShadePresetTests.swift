import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileCornerShadePresetTests: XCTestCase {
    func testSnapshotOpacityGuardsAndStatusLabels() {
        let defaultSnapshot = TileCornerShadePresetSnapshot()
        XCTAssertEqual(defaultSnapshot.strength, .soft)
        XCTAssertTrue(defaultSnapshot.bottomCornersOnly)
        XCTAssertTrue(defaultSnapshot.reduceInDarkMode)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isDarkMode: false), 0.08, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isDarkMode: true), 0.04, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Soft (bottom-only, dark-soft)")

        let none = TileCornerShadePresetSnapshot(
            strength: .none,
            bottomCornersOnly: true,
            reduceInDarkMode: true
        )
        XCTAssertFalse(none.isEnabled)
        XCTAssertEqual(none.effectiveOpacity(isDarkMode: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(none.statusLabel, "None")

        let deepPlain = TileCornerShadePresetSnapshot(
            strength: .deep,
            bottomCornersOnly: false,
            reduceInDarkMode: false
        )
        XCTAssertEqual(deepPlain.effectiveOpacity(isDarkMode: true), 0.26, accuracy: 0.0001)
        XCTAssertEqual(deepPlain.statusLabel, "Deep")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = TileCornerShadePresetController()
        XCTAssertFalse(controller.selectStrength(.soft))
        XCTAssertFalse(controller.setBottomCornersOnly(true))
        XCTAssertFalse(controller.setReduceInDarkMode(true))

        XCTAssertTrue(controller.selectStrength(.medium))
        XCTAssertTrue(controller.setReduceInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Medium (bottom-only)")

        XCTAssertTrue(controller.selectStrength(.none))
        XCTAssertFalse(controller.setBottomCornersOnly(false))
        XCTAssertFalse(controller.setReduceInDarkMode(true))
        XCTAssertTrue(controller.snapshot.bottomCornersOnly)
        XCTAssertFalse(controller.snapshot.reduceInDarkMode)

        XCTAssertTrue(controller.selectStrength(.deep))
        XCTAssertTrue(controller.setBottomCornersOnly(false))
        XCTAssertFalse(controller.snapshot.bottomCornersOnly)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileCornerShadePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_corner_shade_preset.v1"

        let store = UserDefaultsTileCornerShadePresetStore(userDefaults: defaults, key: key)
        let controller = TileCornerShadePresetController(store: store)
        XCTAssertTrue(controller.selectStrength(.deep))
        XCTAssertTrue(controller.setBottomCornersOnly(false))

        let reloaded = TileCornerShadePresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.strength, .deep)
        XCTAssertFalse(reloaded.snapshot.bottomCornersOnly)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = TileCornerShadePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStrength(.none))
        XCTAssertFalse(corrupted.setBottomCornersOnly(true))
        XCTAssertFalse(corrupted.setReduceInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileCornerShadePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTileCornerShadePresetStore: TileCornerShadePresetStore {
            private(set) var clearCount = 0
            private let snapshot = TileCornerShadePresetSnapshot()

            func load() throws -> TileCornerShadePresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TileCornerShadePresetSnapshot) throws {
                throw TileCornerShadePresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTileCornerShadePresetStore()
        let controller = TileCornerShadePresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStrength(.medium))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TileCornerShadePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let noneCard = TileCornerShadePresetCardView(
            snapshot: TileCornerShadePresetSnapshot(strength: .none, bottomCornersOnly: true, reduceInDarkMode: true)
        )
        XCTAssertEqual(noneCard.visualState, .off)
        XCTAssertEqual(noneCard.bottomCornersButtonLabel, "Bottom Only: Disabled")
        XCTAssertEqual(noneCard.darkSoftButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(noneCard.accessibilitySummary, "Tile corner shade: None")
        _ = noneCard.body

        let softCard = TileCornerShadePresetCardView(
            snapshot: TileCornerShadePresetSnapshot(strength: .soft, bottomCornersOnly: true, reduceInDarkMode: false)
        )
        XCTAssertEqual(softCard.visualState, .light)
        XCTAssertEqual(softCard.bottomCornersButtonLabel, "Bottom Only: On")
        XCTAssertEqual(softCard.darkSoftButtonLabel, "Dark Soft: Off")
        _ = softCard.body

        var selectedStrength: TileCornerShadeStrength?
        var toggledBottom = false
        var toggledDark = false
        let deepCard = TileCornerShadePresetCardView(
            snapshot: TileCornerShadePresetSnapshot(strength: .deep, bottomCornersOnly: true, reduceInDarkMode: true),
            onSelectStrength: { selectedStrength = $0 },
            onToggleBottomCornersOnly: { toggledBottom = true },
            onToggleReduceInDarkMode: { toggledDark = true }
        )
        XCTAssertEqual(deepCard.visualState, .shaded)
        XCTAssertEqual(deepCard.bottomCornersButtonLabel, "Bottom Only: On")
        XCTAssertEqual(deepCard.darkSoftButtonLabel, "Dark Soft: On")
        XCTAssertTrue(deepCard.accessibilitySummary.contains("Applied to bottom corners only"))
        XCTAssertTrue(deepCard.accessibilitySummary.contains("Reduced in dark mode"))
        deepCard.onSelectStrength?(.medium)
        deepCard.onToggleBottomCornersOnly?()
        deepCard.onToggleReduceInDarkMode?()
        XCTAssertEqual(selectedStrength, .medium)
        XCTAssertTrue(toggledBottom)
        XCTAssertTrue(toggledDark)
        _ = deepCard.body

        var didReset = false
        let errorBanner = TileCornerShadePresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
