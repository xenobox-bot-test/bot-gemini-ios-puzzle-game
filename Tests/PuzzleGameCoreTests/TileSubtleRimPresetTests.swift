import XCTest
@testable import PuzzleGameCore

final class TileSubtleRimPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = TileSubtleRimPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .hairline)
        XCTAssertEqual(defaultSnapshot.effectiveRimWidth(), 0.75, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveRimWidth(tileValue: 512), 0.9, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveRimWidth(isPaused: true), 0.45, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Hairline (high-rim, pause-mute)")

        let offSnapshot = TileSubtleRimPresetSnapshot(style: .off, brightenHighTiles: true, muteWhenPaused: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveRimWidth(tileValue: 512, isPaused: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = TileSubtleRimPresetSnapshot(style: .bold, brightenHighTiles: false, muteWhenPaused: false)
        XCTAssertEqual(maxPlain.effectiveRimWidth(tileValue: 512, isPaused: true), 2.5, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Bold")

        let maxScaled = TileSubtleRimPresetSnapshot(style: .bold, brightenHighTiles: true, muteWhenPaused: false)
        let scaledValue = maxScaled.effectiveRimWidth(tileValue: 512)
        XCTAssertEqual(scaledValue, 3.0, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 5.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileSubtleRimPresetController()
        XCTAssertFalse(controller.selectStyle(.hairline))
        XCTAssertFalse(controller.setBrightenHighTiles(true))
        XCTAssertFalse(controller.setMuteWhenPaused(true))

        XCTAssertTrue(controller.selectStyle(.crisp))
        XCTAssertTrue(controller.setMuteWhenPaused(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Crisp (high-rim)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setBrightenHighTiles(false))
        XCTAssertFalse(controller.setMuteWhenPaused(true))
        XCTAssertTrue(controller.snapshot.brightenHighTiles)
        XCTAssertFalse(controller.snapshot.muteWhenPaused)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileSubtleRimPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.tile_subtle_rim_preset.v1"
        let store = UserDefaultsTileSubtleRimPresetStore(userDefaults: defaults, key: key)
        let controller = TileSubtleRimPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.bold))
        XCTAssertTrue(controller.setBrightenHighTiles(false))
        let reloaded = TileSubtleRimPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.tile_subtle_rim_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = TileSubtleRimPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setBrightenHighTiles(true))
        XCTAssertFalse(corrupted.setMuteWhenPaused(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileSubtleRimPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: TileSubtleRimPresetStore {
            func load() throws -> TileSubtleRimPresetSnapshot { TileSubtleRimPresetSnapshot() }
            func save(_ snapshot: TileSubtleRimPresetSnapshot) throws { throw TileSubtleRimPresetError.saveFailed }
            func clear() {}
        }

        let controller = TileSubtleRimPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.bold))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileSubtleRimPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = TileSubtleRimPresetCardView(
            snapshot: TileSubtleRimPresetSnapshot(style: .off, brightenHighTiles: true, muteWhenPaused: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "High Tile Rim: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Pause Mute: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile subtle rim: Off")
        _ = offCard.body

        let lightCard = TileSubtleRimPresetCardView(
            snapshot: TileSubtleRimPresetSnapshot(style: .hairline, brightenHighTiles: true, muteWhenPaused: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "High Tile Rim: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Pause Mute: Off")
        _ = lightCard.body

        var selected: TileSubtleRimStyle?
        let pronouncedCard = TileSubtleRimPresetCardView(
            snapshot: TileSubtleRimPresetSnapshot(style: .bold, brightenHighTiles: false, muteWhenPaused: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.crisp)
        XCTAssertEqual(selected, .crisp)
        _ = pronouncedCard.body

        var didReset = false
        let banner = TileSubtleRimPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
