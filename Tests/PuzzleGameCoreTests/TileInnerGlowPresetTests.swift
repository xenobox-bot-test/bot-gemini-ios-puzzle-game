import XCTest
@testable import PuzzleGameCore

final class TileInnerGlowPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = TileInnerGlowPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .soft)
        XCTAssertEqual(defaultSnapshot.effectiveInnerGlowOpacity(), 0.1, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveInnerGlowOpacity(inMergeChain: true), 0.12, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveInnerGlowOpacity(isDarkMode: true), 0.06, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Soft (chain-boost, dark-soft)")

        let offSnapshot = TileInnerGlowPresetSnapshot(style: .off, boostOnMergeChain: true, softenInDarkMode: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveInnerGlowOpacity(inMergeChain: true, isDarkMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = TileInnerGlowPresetSnapshot(style: .vivid, boostOnMergeChain: false, softenInDarkMode: false)
        XCTAssertEqual(maxPlain.effectiveInnerGlowOpacity(inMergeChain: true, isDarkMode: true), 0.32, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Vivid")

        let maxScaled = TileInnerGlowPresetSnapshot(style: .vivid, boostOnMergeChain: true, softenInDarkMode: false)
        let scaledValue = maxScaled.effectiveInnerGlowOpacity(inMergeChain: true)
        XCTAssertEqual(scaledValue, 0.384, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileInnerGlowPresetController()
        XCTAssertFalse(controller.selectStyle(.soft))
        XCTAssertFalse(controller.setBoostOnMergeChain(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.warm))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Warm (chain-boost)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setBoostOnMergeChain(false))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertTrue(controller.snapshot.boostOnMergeChain)
        XCTAssertFalse(controller.snapshot.softenInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileInnerGlowPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.tile_inner_glow_preset.v1"
        let store = UserDefaultsTileInnerGlowPresetStore(userDefaults: defaults, key: key)
        let controller = TileInnerGlowPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.vivid))
        XCTAssertTrue(controller.setBoostOnMergeChain(false))
        let reloaded = TileInnerGlowPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.tile_inner_glow_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = TileInnerGlowPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setBoostOnMergeChain(true))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileInnerGlowPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: TileInnerGlowPresetStore {
            func load() throws -> TileInnerGlowPresetSnapshot { TileInnerGlowPresetSnapshot() }
            func save(_ snapshot: TileInnerGlowPresetSnapshot) throws { throw TileInnerGlowPresetError.saveFailed }
            func clear() {}
        }

        let controller = TileInnerGlowPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.vivid))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileInnerGlowPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = TileInnerGlowPresetCardView(
            snapshot: TileInnerGlowPresetSnapshot(style: .off, boostOnMergeChain: true, softenInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Chain Boost: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile inner glow: Off")
        _ = offCard.body

        let lightCard = TileInnerGlowPresetCardView(
            snapshot: TileInnerGlowPresetSnapshot(style: .soft, boostOnMergeChain: true, softenInDarkMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Chain Boost: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Dark Soft: Off")
        _ = lightCard.body

        var selected: TileInnerGlowStyle?
        let pronouncedCard = TileInnerGlowPresetCardView(
            snapshot: TileInnerGlowPresetSnapshot(style: .vivid, boostOnMergeChain: false, softenInDarkMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.warm)
        XCTAssertEqual(selected, .warm)
        _ = pronouncedCard.body

        var didReset = false
        let banner = TileInnerGlowPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
