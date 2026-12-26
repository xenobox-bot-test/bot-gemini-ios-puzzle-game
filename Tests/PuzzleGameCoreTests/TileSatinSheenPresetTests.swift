import XCTest
@testable import PuzzleGameCore

final class TileSatinSheenPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = TileSatinSheenPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .subtle)
        XCTAssertEqual(defaultSnapshot.effectiveSheenOpacity(), 0.08, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveSheenOpacity(tileValue: 512), 0.096, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveSheenOpacity(reduceMotion: true), 0.04, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Subtle (high-boost, motion-mute)")

        let offSnapshot = TileSatinSheenPresetSnapshot(style: .off, boostOnHighTiles: true, muteInReducedMotion: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveSheenOpacity(tileValue: 512, reduceMotion: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = TileSatinSheenPresetSnapshot(style: .luminous, boostOnHighTiles: false, muteInReducedMotion: false)
        XCTAssertEqual(maxPlain.effectiveSheenOpacity(tileValue: 512, reduceMotion: true), 0.28, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Luminous")

        let maxScaled = TileSatinSheenPresetSnapshot(style: .luminous, boostOnHighTiles: true, muteInReducedMotion: false)
        let scaledValue = maxScaled.effectiveSheenOpacity(tileValue: 512)
        XCTAssertEqual(scaledValue, 0.336, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileSatinSheenPresetController()
        XCTAssertFalse(controller.selectStyle(.subtle))
        XCTAssertFalse(controller.setBoostOnHighTiles(true))
        XCTAssertFalse(controller.setMuteInReducedMotion(true))

        XCTAssertTrue(controller.selectStyle(.silky))
        XCTAssertTrue(controller.setMuteInReducedMotion(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Silky (high-boost)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setBoostOnHighTiles(false))
        XCTAssertFalse(controller.setMuteInReducedMotion(true))
        XCTAssertTrue(controller.snapshot.boostOnHighTiles)
        XCTAssertFalse(controller.snapshot.muteInReducedMotion)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileSatinSheenPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.tile_satin_sheen_preset.v1"
        let store = UserDefaultsTileSatinSheenPresetStore(userDefaults: defaults, key: key)
        let controller = TileSatinSheenPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.luminous))
        XCTAssertTrue(controller.setBoostOnHighTiles(false))
        let reloaded = TileSatinSheenPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.tile_satin_sheen_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = TileSatinSheenPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setBoostOnHighTiles(true))
        XCTAssertFalse(corrupted.setMuteInReducedMotion(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileSatinSheenPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: TileSatinSheenPresetStore {
            func load() throws -> TileSatinSheenPresetSnapshot { TileSatinSheenPresetSnapshot() }
            func save(_ snapshot: TileSatinSheenPresetSnapshot) throws { throw TileSatinSheenPresetError.saveFailed }
            func clear() {}
        }

        let controller = TileSatinSheenPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.luminous))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileSatinSheenPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = TileSatinSheenPresetCardView(
            snapshot: TileSatinSheenPresetSnapshot(style: .off, boostOnHighTiles: true, muteInReducedMotion: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "High Tile Boost: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Motion Mute: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile satin sheen: Off")
        _ = offCard.body

        let lightCard = TileSatinSheenPresetCardView(
            snapshot: TileSatinSheenPresetSnapshot(style: .subtle, boostOnHighTiles: true, muteInReducedMotion: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "High Tile Boost: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Motion Mute: Off")
        _ = lightCard.body

        var selected: TileSatinSheenStyle?
        let pronouncedCard = TileSatinSheenPresetCardView(
            snapshot: TileSatinSheenPresetSnapshot(style: .luminous, boostOnHighTiles: false, muteInReducedMotion: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.silky)
        XCTAssertEqual(selected, .silky)
        _ = pronouncedCard.body

        var didReset = false
        let banner = TileSatinSheenPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
