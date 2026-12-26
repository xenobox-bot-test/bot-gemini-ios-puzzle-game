import XCTest
@testable import PuzzleGameCore

final class TileHighlightRingPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = TileHighlightRingPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .thin)
        XCTAssertEqual(defaultSnapshot.effectiveRingOpacity(), 0.16, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveRingOpacity(tileValue: 512), 0.192, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveRingOpacity(isDarkMode: true), 0.096, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Thin (high-boost, dark-soft)")

        let offSnapshot = TileHighlightRingPresetSnapshot(
            style: .off,
            emphasizeHighTiles: true,
            softenInDarkMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveRingOpacity(tileValue: 2048, isDarkMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = TileHighlightRingPresetSnapshot(
            style: .pulse,
            emphasizeHighTiles: false,
            softenInDarkMode: false
        )
        XCTAssertEqual(maxPlain.effectiveRingOpacity(tileValue: 2048, isDarkMode: true), 0.4, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Pulse")

        let maxScaled = TileHighlightRingPresetSnapshot(
            style: .pulse,
            emphasizeHighTiles: true,
            softenInDarkMode: false
        )
        let scaledValue = maxScaled.effectiveRingOpacity(tileValue: 512)
        XCTAssertEqual(scaledValue, 0.48, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileHighlightRingPresetController()
        XCTAssertFalse(controller.selectStyle(.thin))
        XCTAssertFalse(controller.setEmphasizeHighTiles(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.bright))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Bright (high-boost)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setEmphasizeHighTiles(false))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertTrue(controller.snapshot.emphasizeHighTiles)
        XCTAssertFalse(controller.snapshot.softenInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileHighlightRingPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.tile_highlight_ring_preset.v1"
        let store = UserDefaultsTileHighlightRingPresetStore(userDefaults: defaults, key: key)
        let controller = TileHighlightRingPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.pulse))
        XCTAssertTrue(controller.setEmphasizeHighTiles(false))
        let reloaded = TileHighlightRingPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.tile_highlight_ring_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = TileHighlightRingPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setEmphasizeHighTiles(true))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileHighlightRingPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: TileHighlightRingPresetStore {
            func load() throws -> TileHighlightRingPresetSnapshot {
                TileHighlightRingPresetSnapshot()
            }
            func save(_ snapshot: TileHighlightRingPresetSnapshot) throws {
                throw TileHighlightRingPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = TileHighlightRingPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.pulse))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileHighlightRingPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = TileHighlightRingPresetCardView(
            snapshot: TileHighlightRingPresetSnapshot(style: .off, emphasizeHighTiles: true, softenInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "High Tile Boost: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile highlight ring: Off")
        _ = offCard.body

        let lightCard = TileHighlightRingPresetCardView(
            snapshot: TileHighlightRingPresetSnapshot(style: .thin, emphasizeHighTiles: true, softenInDarkMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "High Tile Boost: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Dark Soft: Off")
        _ = lightCard.body

        var selected: TileHighlightRingStyle?
        let pronouncedCard = TileHighlightRingPresetCardView(
            snapshot: TileHighlightRingPresetSnapshot(style: .pulse, emphasizeHighTiles: false, softenInDarkMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.bright)
        XCTAssertEqual(selected, .bright)
        _ = pronouncedCard.body

        var didReset = false
        let banner = TileHighlightRingPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
