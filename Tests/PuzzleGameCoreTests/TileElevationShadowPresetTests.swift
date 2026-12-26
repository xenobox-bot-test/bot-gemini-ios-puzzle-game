import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileElevationShadowPresetTests: XCTestCase {
    func testSnapshotShadowRadiusGuardsAndStatusLabels() {
        let defaultSnapshot = TileElevationShadowPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.depth, .soft)
        XCTAssertFalse(defaultSnapshot.flattenInDarkMode)
        XCTAssertTrue(defaultSnapshot.emphasizeHighValueTiles)
        XCTAssertEqual(defaultSnapshot.effectiveShadowRadius(isDarkMode: false, tileValue: 64), 2.0)
        XCTAssertEqual(defaultSnapshot.effectiveShadowRadius(isDarkMode: true, tileValue: 128), 4.0)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Soft (high-tile-boost)")

        let flat = TileElevationShadowPresetSnapshot(
            depth: .flat,
            flattenInDarkMode: true,
            emphasizeHighValueTiles: true
        )
        XCTAssertFalse(flat.hasShadow)
        XCTAssertEqual(flat.effectiveShadowRadius(isDarkMode: false, tileValue: 2048), 0.0)
        XCTAssertEqual(flat.statusLabel, "Flat")

        let darkFlatLifted = TileElevationShadowPresetSnapshot(
            depth: .lifted,
            flattenInDarkMode: true,
            emphasizeHighValueTiles: false
        )
        XCTAssertEqual(darkFlatLifted.effectiveShadowRadius(isDarkMode: true, tileValue: 256), 0.0)
        XCTAssertEqual(darkFlatLifted.effectiveShadowRadius(isDarkMode: false, tileValue: 256), 5.0)
        XCTAssertEqual(darkFlatLifted.statusLabel, "Lifted (dark-flat)")

        let plainDeep = TileElevationShadowPresetSnapshot(
            depth: .deep,
            flattenInDarkMode: false,
            emphasizeHighValueTiles: false
        )
        XCTAssertEqual(plainDeep.statusLabel, "Deep")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = TileElevationShadowPresetController()
        XCTAssertFalse(controller.selectDepth(.soft))
        XCTAssertFalse(controller.setFlattenInDarkMode(false))
        XCTAssertFalse(controller.setEmphasizeHighValueTiles(true))

        XCTAssertTrue(controller.selectDepth(.lifted))
        XCTAssertTrue(controller.setFlattenInDarkMode(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Lifted (dark-flat, high-tile-boost)")

        XCTAssertTrue(controller.selectDepth(.flat))
        XCTAssertFalse(controller.setFlattenInDarkMode(false))
        XCTAssertFalse(controller.setEmphasizeHighValueTiles(false))
        XCTAssertTrue(controller.snapshot.flattenInDarkMode)
        XCTAssertTrue(controller.snapshot.emphasizeHighValueTiles)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileElevationShadowPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_elevation_shadow_preset.v1"

        let store = UserDefaultsTileElevationShadowPresetStore(userDefaults: defaults, key: key)
        let controller = TileElevationShadowPresetController(store: store)
        XCTAssertTrue(controller.selectDepth(.deep))
        XCTAssertTrue(controller.setEmphasizeHighValueTiles(false))

        let reloaded = TileElevationShadowPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.depth, .deep)
        XCTAssertFalse(reloaded.snapshot.emphasizeHighValueTiles)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = TileElevationShadowPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectDepth(.flat))
        XCTAssertFalse(corrupted.setFlattenInDarkMode(true))
        XCTAssertFalse(corrupted.setEmphasizeHighValueTiles(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileElevationShadowPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTileElevationShadowPresetStore: TileElevationShadowPresetStore {
            private(set) var clearCount = 0
            private let snapshot = TileElevationShadowPresetSnapshot()

            func load() throws -> TileElevationShadowPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TileElevationShadowPresetSnapshot) throws {
                throw TileElevationShadowPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTileElevationShadowPresetStore()
        let controller = TileElevationShadowPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectDepth(.deep))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TileElevationShadowPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let flatCard = TileElevationShadowPresetCardView(
            snapshot: TileElevationShadowPresetSnapshot(depth: .flat, flattenInDarkMode: true, emphasizeHighValueTiles: true)
        )
        XCTAssertEqual(flatCard.visualState, .grounded)
        XCTAssertEqual(flatCard.darkFlatButtonLabel, "Dark Flat: Disabled")
        XCTAssertEqual(flatCard.highTileBoostButtonLabel, "High-Tile Boost: Disabled")
        XCTAssertEqual(flatCard.accessibilitySummary, "Tile elevation shadow: Flat")
        _ = flatCard.body

        let softCard = TileElevationShadowPresetCardView(
            snapshot: TileElevationShadowPresetSnapshot(depth: .soft, flattenInDarkMode: true, emphasizeHighValueTiles: false)
        )
        XCTAssertEqual(softCard.visualState, .subtle)
        XCTAssertEqual(softCard.darkFlatButtonLabel, "Dark Flat: On")
        XCTAssertEqual(softCard.highTileBoostButtonLabel, "High-Tile Boost: Off")
        _ = softCard.body

        var selectedDepth: TileElevationShadowOption?
        var toggledDark = false
        var toggledBoost = false
        let deepCard = TileElevationShadowPresetCardView(
            snapshot: TileElevationShadowPresetSnapshot(depth: .deep, flattenInDarkMode: true, emphasizeHighValueTiles: true),
            onSelectDepth: { selectedDepth = $0 },
            onToggleFlattenInDarkMode: { toggledDark = true },
            onToggleEmphasizeHighValueTiles: { toggledBoost = true }
        )
        XCTAssertEqual(deepCard.visualState, .elevated)
        XCTAssertEqual(deepCard.darkFlatButtonLabel, "Dark Flat: On")
        XCTAssertEqual(deepCard.highTileBoostButtonLabel, "High-Tile Boost: On")
        XCTAssertTrue(deepCard.accessibilitySummary.contains("Flattened in dark mode"))
        XCTAssertTrue(deepCard.accessibilitySummary.contains("High-value tiles emphasized"))
        deepCard.onSelectDepth?(.lifted)
        deepCard.onToggleFlattenInDarkMode?()
        deepCard.onToggleEmphasizeHighValueTiles?()
        XCTAssertEqual(selectedDepth, .lifted)
        XCTAssertTrue(toggledDark)
        XCTAssertTrue(toggledBoost)
        _ = deepCard.body

        var didReset = false
        let errorBanner = TileElevationShadowPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
