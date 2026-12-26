import XCTest
@testable import PuzzleGameCore

final class TileOuterGlowPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = TileOuterGlowPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .soft)
        XCTAssertEqual(defaultSnapshot.effectiveGlowOpacity(), 0.12, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveGlowOpacity(tileValue: 512), 0.138, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveGlowOpacity(isDarkMode: true), 0.072, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Soft (high-boost, dark-soft)")

        let offSnapshot = TileOuterGlowPresetSnapshot(style: .off, emphasizeHighTiles: true, softenInDarkMode: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveGlowOpacity(tileValue: 2048, isDarkMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = TileOuterGlowPresetSnapshot(style: .intense, emphasizeHighTiles: false, softenInDarkMode: false)
        XCTAssertEqual(maxPlain.effectiveGlowOpacity(tileValue: 2048, isDarkMode: true), 0.36, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Intense")

        let maxScaled = TileOuterGlowPresetSnapshot(style: .intense, emphasizeHighTiles: true, softenInDarkMode: false)
        let scaledValue = maxScaled.effectiveGlowOpacity(tileValue: 512)
        XCTAssertEqual(scaledValue, 0.414, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileOuterGlowPresetController()
        XCTAssertFalse(controller.selectStyle(.soft))
        XCTAssertFalse(controller.setEmphasizeHighTiles(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.radiant))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Radiant (high-boost)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setEmphasizeHighTiles(false))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertTrue(controller.snapshot.emphasizeHighTiles)
        XCTAssertFalse(controller.snapshot.softenInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileOuterGlowPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.tile_outer_glow_preset.v1"
        let store = UserDefaultsTileOuterGlowPresetStore(userDefaults: defaults, key: key)
        let controller = TileOuterGlowPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.intense))
        XCTAssertTrue(controller.setEmphasizeHighTiles(false))
        let reloaded = TileOuterGlowPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.tile_outer_glow_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = TileOuterGlowPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setEmphasizeHighTiles(true))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileOuterGlowPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: TileOuterGlowPresetStore {
            func load() throws -> TileOuterGlowPresetSnapshot { TileOuterGlowPresetSnapshot() }
            func save(_ snapshot: TileOuterGlowPresetSnapshot) throws { throw TileOuterGlowPresetError.saveFailed }
            func clear() {}
        }

        let controller = TileOuterGlowPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.intense))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileOuterGlowPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = TileOuterGlowPresetCardView(
            snapshot: TileOuterGlowPresetSnapshot(style: .off, emphasizeHighTiles: true, softenInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "High Tile Boost: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile outer glow: Off")
        _ = offCard.body

        let lightCard = TileOuterGlowPresetCardView(
            snapshot: TileOuterGlowPresetSnapshot(style: .soft, emphasizeHighTiles: true, softenInDarkMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "High Tile Boost: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Dark Soft: Off")
        _ = lightCard.body

        var selected: TileOuterGlowStyle?
        let pronouncedCard = TileOuterGlowPresetCardView(
            snapshot: TileOuterGlowPresetSnapshot(style: .intense, emphasizeHighTiles: false, softenInDarkMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.radiant)
        XCTAssertEqual(selected, .radiant)
        _ = pronouncedCard.body

        var didReset = false
        let banner = TileOuterGlowPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
