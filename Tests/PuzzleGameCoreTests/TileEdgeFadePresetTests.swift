import XCTest
@testable import PuzzleGameCore

final class TileEdgeFadePresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = TileEdgeFadePresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .soft)
        XCTAssertEqual(defaultSnapshot.effectiveFadeOpacity(), 0.08, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveFadeOpacity(tileValue: 8), 0.092, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveFadeOpacity(isPaused: true), 0.052, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Soft (low-soften, pause-reduce)")

        let offSnapshot = TileEdgeFadePresetSnapshot(style: .off, softenLowTiles: true, reduceWhenPaused: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveFadeOpacity(tileValue: 8, isPaused: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = TileEdgeFadePresetSnapshot(style: .deep, softenLowTiles: false, reduceWhenPaused: false)
        XCTAssertEqual(maxPlain.effectiveFadeOpacity(tileValue: 8, isPaused: true), 0.28, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Deep")

        let maxScaled = TileEdgeFadePresetSnapshot(style: .deep, softenLowTiles: true, reduceWhenPaused: false)
        let scaledValue = maxScaled.effectiveFadeOpacity(tileValue: 8)
        XCTAssertEqual(scaledValue, 0.322, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileEdgeFadePresetController()
        XCTAssertFalse(controller.selectStyle(.soft))
        XCTAssertFalse(controller.setSoftenLowTiles(true))
        XCTAssertFalse(controller.setReduceWhenPaused(true))

        XCTAssertTrue(controller.selectStyle(.smooth))
        XCTAssertTrue(controller.setReduceWhenPaused(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Smooth (low-soften)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setSoftenLowTiles(false))
        XCTAssertFalse(controller.setReduceWhenPaused(true))
        XCTAssertTrue(controller.snapshot.softenLowTiles)
        XCTAssertFalse(controller.snapshot.reduceWhenPaused)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileEdgeFadePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.tile_edge_fade_preset.v1"
        let store = UserDefaultsTileEdgeFadePresetStore(userDefaults: defaults, key: key)
        let controller = TileEdgeFadePresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.deep))
        XCTAssertTrue(controller.setSoftenLowTiles(false))
        let reloaded = TileEdgeFadePresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.tile_edge_fade_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = TileEdgeFadePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setSoftenLowTiles(true))
        XCTAssertFalse(corrupted.setReduceWhenPaused(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileEdgeFadePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: TileEdgeFadePresetStore {
            func load() throws -> TileEdgeFadePresetSnapshot { TileEdgeFadePresetSnapshot() }
            func save(_ snapshot: TileEdgeFadePresetSnapshot) throws { throw TileEdgeFadePresetError.saveFailed }
            func clear() {}
        }

        let controller = TileEdgeFadePresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.deep))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileEdgeFadePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = TileEdgeFadePresetCardView(
            snapshot: TileEdgeFadePresetSnapshot(style: .off, softenLowTiles: true, reduceWhenPaused: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Low Tile Soften: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Pause Reduce: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile edge fade: Off")
        _ = offCard.body

        let lightCard = TileEdgeFadePresetCardView(
            snapshot: TileEdgeFadePresetSnapshot(style: .soft, softenLowTiles: true, reduceWhenPaused: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Low Tile Soften: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Pause Reduce: Off")
        _ = lightCard.body

        var selected: TileEdgeFadeStyle?
        let pronouncedCard = TileEdgeFadePresetCardView(
            snapshot: TileEdgeFadePresetSnapshot(style: .deep, softenLowTiles: false, reduceWhenPaused: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.smooth)
        XCTAssertEqual(selected, .smooth)
        _ = pronouncedCard.body

        var didReset = false
        let banner = TileEdgeFadePresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
