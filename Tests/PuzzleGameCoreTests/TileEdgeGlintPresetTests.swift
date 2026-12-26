import XCTest
@testable import PuzzleGameCore

final class TileEdgeGlintPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = TileEdgeGlintPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .subtle)
        XCTAssertEqual(defaultSnapshot.effectiveGlintOpacity(), 0.1, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveGlintOpacity(tileValue: 512), 0.115, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveGlintOpacity(reduceMotion: true), 0.05, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Subtle (high-boost, motion-mute)")

        let offSnapshot = TileEdgeGlintPresetSnapshot(style: .off, boostOnHighTiles: true, muteInReducedMotion: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveGlintOpacity(tileValue: 512, reduceMotion: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = TileEdgeGlintPresetSnapshot(style: .spark, boostOnHighTiles: false, muteInReducedMotion: false)
        XCTAssertEqual(maxPlain.effectiveGlintOpacity(tileValue: 512, reduceMotion: true), 0.34, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Spark")

        let maxScaled = TileEdgeGlintPresetSnapshot(style: .spark, boostOnHighTiles: true, muteInReducedMotion: false)
        let scaledValue = maxScaled.effectiveGlintOpacity(tileValue: 512)
        XCTAssertEqual(scaledValue, 0.391, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileEdgeGlintPresetController()
        XCTAssertFalse(controller.selectStyle(.subtle))
        XCTAssertFalse(controller.setBoostOnHighTiles(true))
        XCTAssertFalse(controller.setMuteInReducedMotion(true))

        XCTAssertTrue(controller.selectStyle(.crisp))
        XCTAssertTrue(controller.setMuteInReducedMotion(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Crisp (high-boost)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setBoostOnHighTiles(false))
        XCTAssertFalse(controller.setMuteInReducedMotion(true))
        XCTAssertTrue(controller.snapshot.boostOnHighTiles)
        XCTAssertFalse(controller.snapshot.muteInReducedMotion)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileEdgeGlintPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.tile_edge_glint_preset.v1"
        let store = UserDefaultsTileEdgeGlintPresetStore(userDefaults: defaults, key: key)
        let controller = TileEdgeGlintPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.spark))
        XCTAssertTrue(controller.setBoostOnHighTiles(false))
        let reloaded = TileEdgeGlintPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.tile_edge_glint_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = TileEdgeGlintPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setBoostOnHighTiles(true))
        XCTAssertFalse(corrupted.setMuteInReducedMotion(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileEdgeGlintPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: TileEdgeGlintPresetStore {
            func load() throws -> TileEdgeGlintPresetSnapshot { TileEdgeGlintPresetSnapshot() }
            func save(_ snapshot: TileEdgeGlintPresetSnapshot) throws { throw TileEdgeGlintPresetError.saveFailed }
            func clear() {}
        }

        let controller = TileEdgeGlintPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.spark))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileEdgeGlintPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = TileEdgeGlintPresetCardView(
            snapshot: TileEdgeGlintPresetSnapshot(style: .off, boostOnHighTiles: true, muteInReducedMotion: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "High Tile Boost: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Motion Mute: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile edge glint: Off")
        _ = offCard.body

        let lightCard = TileEdgeGlintPresetCardView(
            snapshot: TileEdgeGlintPresetSnapshot(style: .subtle, boostOnHighTiles: true, muteInReducedMotion: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "High Tile Boost: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Motion Mute: Off")
        _ = lightCard.body

        var selected: TileEdgeGlintStyle?
        let pronouncedCard = TileEdgeGlintPresetCardView(
            snapshot: TileEdgeGlintPresetSnapshot(style: .spark, boostOnHighTiles: false, muteInReducedMotion: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.crisp)
        XCTAssertEqual(selected, .crisp)
        _ = pronouncedCard.body

        var didReset = false
        let banner = TileEdgeGlintPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
