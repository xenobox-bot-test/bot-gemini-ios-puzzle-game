import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileInnerBevelPresetTests: XCTestCase {
    func testSnapshotInsetGuardsAndStatusLabels() {
        let defaultSnapshot = TileInnerBevelPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.depth, .subtle)
        XCTAssertFalse(defaultSnapshot.flipInDarkMode)
        XCTAssertTrue(defaultSnapshot.softenLowValueTiles)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.effectiveInsetPoints(isDarkMode: false, isLowValueTile: false), 1.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveInsetPoints(isDarkMode: false, isLowValueTile: true), 0.5, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Subtle (soft-low)")

        let flat = TileInnerBevelPresetSnapshot(
            depth: .flat,
            flipInDarkMode: true,
            softenLowValueTiles: true
        )
        XCTAssertFalse(flat.isEnabled)
        XCTAssertEqual(flat.effectiveInsetPoints(isDarkMode: true, isLowValueTile: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(flat.statusLabel, "Flat")

        let deepFlipped = TileInnerBevelPresetSnapshot(
            depth: .deep,
            flipInDarkMode: true,
            softenLowValueTiles: false
        )
        XCTAssertEqual(deepFlipped.effectiveInsetPoints(isDarkMode: false, isLowValueTile: true), 3.5, accuracy: 0.0001)
        XCTAssertEqual(deepFlipped.effectiveInsetPoints(isDarkMode: true, isLowValueTile: true), -3.5, accuracy: 0.0001)
        XCTAssertEqual(deepFlipped.statusLabel, "Deep (dark-flip)")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = TileInnerBevelPresetController()
        XCTAssertFalse(controller.selectDepth(.subtle))
        XCTAssertFalse(controller.setFlipInDarkMode(false))
        XCTAssertFalse(controller.setSoftenLowValueTiles(true))

        XCTAssertTrue(controller.selectDepth(.sculpted))
        XCTAssertTrue(controller.setFlipInDarkMode(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Sculpted (dark-flip, soft-low)")

        XCTAssertTrue(controller.selectDepth(.flat))
        XCTAssertFalse(controller.setFlipInDarkMode(false))
        XCTAssertFalse(controller.setSoftenLowValueTiles(false))
        XCTAssertTrue(controller.snapshot.flipInDarkMode)
        XCTAssertTrue(controller.snapshot.softenLowValueTiles)

        XCTAssertTrue(controller.selectDepth(.deep))
        XCTAssertTrue(controller.setFlipInDarkMode(false))
        XCTAssertFalse(controller.snapshot.flipInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileInnerBevelPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_inner_bevel_preset.v1"

        let store = UserDefaultsTileInnerBevelPresetStore(userDefaults: defaults, key: key)
        let controller = TileInnerBevelPresetController(store: store)
        XCTAssertTrue(controller.selectDepth(.deep))
        XCTAssertTrue(controller.setSoftenLowValueTiles(false))

        let reloaded = TileInnerBevelPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.depth, .deep)
        XCTAssertFalse(reloaded.snapshot.softenLowValueTiles)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = TileInnerBevelPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectDepth(.flat))
        XCTAssertFalse(corrupted.setFlipInDarkMode(true))
        XCTAssertFalse(corrupted.setSoftenLowValueTiles(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileInnerBevelPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTileInnerBevelPresetStore: TileInnerBevelPresetStore {
            private(set) var clearCount = 0
            private let snapshot = TileInnerBevelPresetSnapshot()

            func load() throws -> TileInnerBevelPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TileInnerBevelPresetSnapshot) throws {
                throw TileInnerBevelPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTileInnerBevelPresetStore()
        let controller = TileInnerBevelPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectDepth(.sculpted))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TileInnerBevelPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let flatCard = TileInnerBevelPresetCardView(
            snapshot: TileInnerBevelPresetSnapshot(depth: .flat, flipInDarkMode: true, softenLowValueTiles: true)
        )
        XCTAssertEqual(flatCard.visualState, .flat)
        XCTAssertEqual(flatCard.darkFlipButtonLabel, "Dark Flip: Disabled")
        XCTAssertEqual(flatCard.softLowButtonLabel, "Soft Low Tiles: Disabled")
        XCTAssertEqual(flatCard.accessibilitySummary, "Tile inner bevel: Flat")
        _ = flatCard.body

        let gentleCard = TileInnerBevelPresetCardView(
            snapshot: TileInnerBevelPresetSnapshot(depth: .subtle, flipInDarkMode: false, softenLowValueTiles: true)
        )
        XCTAssertEqual(gentleCard.visualState, .gentle)
        XCTAssertEqual(gentleCard.darkFlipButtonLabel, "Dark Flip: Off")
        XCTAssertEqual(gentleCard.softLowButtonLabel, "Soft Low Tiles: On")
        _ = gentleCard.body

        var selectedDepth: TileInnerBevelDepth?
        var toggledFlip = false
        var toggledSoft = false
        let carvedCard = TileInnerBevelPresetCardView(
            snapshot: TileInnerBevelPresetSnapshot(depth: .deep, flipInDarkMode: true, softenLowValueTiles: true),
            onSelectDepth: { selectedDepth = $0 },
            onToggleFlipInDarkMode: { toggledFlip = true },
            onToggleSoftenLowValueTiles: { toggledSoft = true }
        )
        XCTAssertEqual(carvedCard.visualState, .carved)
        XCTAssertEqual(carvedCard.darkFlipButtonLabel, "Dark Flip: On")
        XCTAssertEqual(carvedCard.softLowButtonLabel, "Soft Low Tiles: On")
        XCTAssertTrue(carvedCard.accessibilitySummary.contains("Flipped in dark mode"))
        XCTAssertTrue(carvedCard.accessibilitySummary.contains("Softened on low-value tiles"))
        carvedCard.onSelectDepth?(.sculpted)
        carvedCard.onToggleFlipInDarkMode?()
        carvedCard.onToggleSoftenLowValueTiles?()
        XCTAssertEqual(selectedDepth, .sculpted)
        XCTAssertTrue(toggledFlip)
        XCTAssertTrue(toggledSoft)
        _ = carvedCard.body

        var didReset = false
        let errorBanner = TileInnerBevelPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
