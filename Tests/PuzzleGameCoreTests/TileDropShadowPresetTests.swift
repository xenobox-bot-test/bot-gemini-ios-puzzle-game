import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileDropShadowPresetTests: XCTestCase {
    func testSnapshotRadiusGuardsAndStatusLabels() {
        let defaultSnapshot = TileDropShadowPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.depth, .soft)
        XCTAssertTrue(defaultSnapshot.reduceInDarkMode)
        XCTAssertFalse(defaultSnapshot.highTilesOnly)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.effectiveRadiusPoints(isDarkMode: false), 2.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveRadiusPoints(isDarkMode: true), 1.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Soft (dark-soft)")

        let none = TileDropShadowPresetSnapshot(
            depth: .none,
            reduceInDarkMode: true,
            highTilesOnly: true
        )
        XCTAssertFalse(none.isEnabled)
        XCTAssertEqual(none.effectiveRadiusPoints(isDarkMode: false, isHighValueTile: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(none.statusLabel, "None")

        let deepHigh = TileDropShadowPresetSnapshot(
            depth: .deep,
            reduceInDarkMode: false,
            highTilesOnly: true
        )
        XCTAssertEqual(deepHigh.effectiveRadiusPoints(isDarkMode: true, isHighValueTile: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(deepHigh.effectiveRadiusPoints(isDarkMode: true, isHighValueTile: true), 7.5, accuracy: 0.0001)
        XCTAssertEqual(deepHigh.statusLabel, "Deep (high-tiles-only)")
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileDropShadowPresetController()
        XCTAssertFalse(controller.selectDepth(.soft))
        XCTAssertFalse(controller.setReduceInDarkMode(true))
        XCTAssertFalse(controller.setHighTilesOnly(false))

        XCTAssertTrue(controller.selectDepth(.medium))
        XCTAssertTrue(controller.setHighTilesOnly(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Medium (dark-soft, high-tiles-only)")

        XCTAssertTrue(controller.selectDepth(.none))
        XCTAssertFalse(controller.setReduceInDarkMode(false))
        XCTAssertFalse(controller.setHighTilesOnly(false))
        XCTAssertTrue(controller.snapshot.reduceInDarkMode)
        XCTAssertTrue(controller.snapshot.highTilesOnly)

        XCTAssertTrue(controller.selectDepth(.deep))
        XCTAssertTrue(controller.setReduceInDarkMode(false))
        XCTAssertFalse(controller.snapshot.reduceInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileDropShadowPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_drop_shadow_preset.v1"

        let store = UserDefaultsTileDropShadowPresetStore(userDefaults: defaults, key: key)
        let controller = TileDropShadowPresetController(store: store)
        XCTAssertTrue(controller.selectDepth(.deep))
        XCTAssertTrue(controller.setHighTilesOnly(true))

        let reloaded = TileDropShadowPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.depth, .deep)
        XCTAssertTrue(reloaded.snapshot.highTilesOnly)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = TileDropShadowPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectDepth(.none))
        XCTAssertFalse(corrupted.setReduceInDarkMode(false))
        XCTAssertFalse(corrupted.setHighTilesOnly(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileDropShadowPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTileDropShadowPresetStore: TileDropShadowPresetStore {
            private(set) var clearCount = 0
            private let snapshot = TileDropShadowPresetSnapshot()

            func load() throws -> TileDropShadowPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TileDropShadowPresetSnapshot) throws {
                throw TileDropShadowPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTileDropShadowPresetStore()
        let controller = TileDropShadowPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectDepth(.medium))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TileDropShadowPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let noneCard = TileDropShadowPresetCardView(
            snapshot: TileDropShadowPresetSnapshot(depth: .none, reduceInDarkMode: true, highTilesOnly: true)
        )
        XCTAssertEqual(noneCard.visualState, .flat)
        XCTAssertEqual(noneCard.darkSoftButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(noneCard.highTilesButtonLabel, "High Tiles Only: Disabled")
        XCTAssertEqual(noneCard.accessibilitySummary, "Tile drop shadow: None")
        _ = noneCard.body

        let softCard = TileDropShadowPresetCardView(
            snapshot: TileDropShadowPresetSnapshot(depth: .soft, reduceInDarkMode: true, highTilesOnly: false)
        )
        XCTAssertEqual(softCard.visualState, .subtle)
        XCTAssertEqual(softCard.darkSoftButtonLabel, "Dark Soft: On")
        XCTAssertEqual(softCard.highTilesButtonLabel, "High Tiles Only: Off")
        _ = softCard.body

        var selectedDepth: TileDropShadowDepth?
        var toggledDark = false
        var toggledHigh = false
        let deepCard = TileDropShadowPresetCardView(
            snapshot: TileDropShadowPresetSnapshot(depth: .deep, reduceInDarkMode: true, highTilesOnly: true),
            onSelectDepth: { selectedDepth = $0 },
            onToggleReduceInDarkMode: { toggledDark = true },
            onToggleHighTilesOnly: { toggledHigh = true }
        )
        XCTAssertEqual(deepCard.visualState, .lifted)
        XCTAssertTrue(deepCard.accessibilitySummary.contains("Reduced in dark mode"))
        XCTAssertTrue(deepCard.accessibilitySummary.contains("Applied to high-value tiles only"))
        deepCard.onSelectDepth?(.medium)
        deepCard.onToggleReduceInDarkMode?()
        deepCard.onToggleHighTilesOnly?()
        XCTAssertEqual(selectedDepth, .medium)
        XCTAssertTrue(toggledDark)
        XCTAssertTrue(toggledHigh)
        _ = deepCard.body

        var didReset = false
        let errorBanner = TileDropShadowPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
