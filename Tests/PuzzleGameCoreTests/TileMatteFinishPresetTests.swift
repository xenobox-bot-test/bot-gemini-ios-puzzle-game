import XCTest
@testable import PuzzleGameCore

final class TileMatteFinishPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = TileMatteFinishPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .light)
        XCTAssertEqual(defaultSnapshot.effectiveMatteStrength(), 0.12, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveMatteStrength(tileValue: 8), 0.144, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveMatteStrength(isPaused: true), 0.078, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Light (low-boost, pause-reduce)")

        let offSnapshot = TileMatteFinishPresetSnapshot(style: .off, enhanceLowTiles: true, reduceWhenPaused: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveMatteStrength(tileValue: 8, isPaused: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = TileMatteFinishPresetSnapshot(style: .chalk, enhanceLowTiles: false, reduceWhenPaused: false)
        XCTAssertEqual(maxPlain.effectiveMatteStrength(tileValue: 8, isPaused: true), 0.36, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Chalk")

        let maxScaled = TileMatteFinishPresetSnapshot(style: .chalk, enhanceLowTiles: true, reduceWhenPaused: false)
        let scaledValue = maxScaled.effectiveMatteStrength(tileValue: 8)
        XCTAssertEqual(scaledValue, 0.432, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileMatteFinishPresetController()
        XCTAssertFalse(controller.selectStyle(.light))
        XCTAssertFalse(controller.setEnhanceLowTiles(true))
        XCTAssertFalse(controller.setReduceWhenPaused(true))

        XCTAssertTrue(controller.selectStyle(.velvet))
        XCTAssertTrue(controller.setReduceWhenPaused(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Velvet (low-boost)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setEnhanceLowTiles(false))
        XCTAssertFalse(controller.setReduceWhenPaused(true))
        XCTAssertTrue(controller.snapshot.enhanceLowTiles)
        XCTAssertFalse(controller.snapshot.reduceWhenPaused)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileMatteFinishPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.tile_matte_finish_preset.v1"
        let store = UserDefaultsTileMatteFinishPresetStore(userDefaults: defaults, key: key)
        let controller = TileMatteFinishPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.chalk))
        XCTAssertTrue(controller.setEnhanceLowTiles(false))
        let reloaded = TileMatteFinishPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.tile_matte_finish_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = TileMatteFinishPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setEnhanceLowTiles(true))
        XCTAssertFalse(corrupted.setReduceWhenPaused(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileMatteFinishPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: TileMatteFinishPresetStore {
            func load() throws -> TileMatteFinishPresetSnapshot { TileMatteFinishPresetSnapshot() }
            func save(_ snapshot: TileMatteFinishPresetSnapshot) throws { throw TileMatteFinishPresetError.saveFailed }
            func clear() {}
        }

        let controller = TileMatteFinishPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.chalk))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileMatteFinishPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = TileMatteFinishPresetCardView(
            snapshot: TileMatteFinishPresetSnapshot(style: .off, enhanceLowTiles: true, reduceWhenPaused: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Low Tile Boost: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Pause Reduce: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile matte finish: Off")
        _ = offCard.body

        let lightCard = TileMatteFinishPresetCardView(
            snapshot: TileMatteFinishPresetSnapshot(style: .light, enhanceLowTiles: true, reduceWhenPaused: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Low Tile Boost: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Pause Reduce: Off")
        _ = lightCard.body

        var selected: TileMatteFinishStyle?
        let pronouncedCard = TileMatteFinishPresetCardView(
            snapshot: TileMatteFinishPresetSnapshot(style: .chalk, enhanceLowTiles: false, reduceWhenPaused: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.velvet)
        XCTAssertEqual(selected, .velvet)
        _ = pronouncedCard.body

        var didReset = false
        let banner = TileMatteFinishPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
