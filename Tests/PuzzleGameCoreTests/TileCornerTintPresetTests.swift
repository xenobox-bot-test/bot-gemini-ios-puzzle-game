import XCTest
@testable import PuzzleGameCore

final class TileCornerTintPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = TileCornerTintPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .whisper)
        XCTAssertEqual(defaultSnapshot.effectiveTintOpacity(), 0.08, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveTintOpacity(tileValue: 512), 0.096, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveTintOpacity(isDarkMode: true), 0.048, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Whisper (high-accent, dark-soft)")

        let offSnapshot = TileCornerTintPresetSnapshot(style: .off, accentHighTiles: true, softenInDarkMode: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveTintOpacity(tileValue: 512, isDarkMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = TileCornerTintPresetSnapshot(style: .vivid, accentHighTiles: false, softenInDarkMode: false)
        XCTAssertEqual(maxPlain.effectiveTintOpacity(tileValue: 512, isDarkMode: true), 0.28, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Vivid")

        let maxScaled = TileCornerTintPresetSnapshot(style: .vivid, accentHighTiles: true, softenInDarkMode: false)
        let scaledValue = maxScaled.effectiveTintOpacity(tileValue: 512)
        XCTAssertEqual(scaledValue, 0.336, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileCornerTintPresetController()
        XCTAssertFalse(controller.selectStyle(.whisper))
        XCTAssertFalse(controller.setAccentHighTiles(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.balanced))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Balanced (high-accent)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setAccentHighTiles(false))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertTrue(controller.snapshot.accentHighTiles)
        XCTAssertFalse(controller.snapshot.softenInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileCornerTintPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.tile_corner_tint_preset.v1"
        let store = UserDefaultsTileCornerTintPresetStore(userDefaults: defaults, key: key)
        let controller = TileCornerTintPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.vivid))
        XCTAssertTrue(controller.setAccentHighTiles(false))
        let reloaded = TileCornerTintPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.tile_corner_tint_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = TileCornerTintPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setAccentHighTiles(true))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileCornerTintPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: TileCornerTintPresetStore {
            func load() throws -> TileCornerTintPresetSnapshot { TileCornerTintPresetSnapshot() }
            func save(_ snapshot: TileCornerTintPresetSnapshot) throws { throw TileCornerTintPresetError.saveFailed }
            func clear() {}
        }

        let controller = TileCornerTintPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.vivid))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileCornerTintPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = TileCornerTintPresetCardView(
            snapshot: TileCornerTintPresetSnapshot(style: .off, accentHighTiles: true, softenInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "High Tile Accent: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile corner tint: Off")
        _ = offCard.body

        let lightCard = TileCornerTintPresetCardView(
            snapshot: TileCornerTintPresetSnapshot(style: .whisper, accentHighTiles: true, softenInDarkMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "High Tile Accent: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Dark Soft: Off")
        _ = lightCard.body

        var selected: TileCornerTintStyle?
        let pronouncedCard = TileCornerTintPresetCardView(
            snapshot: TileCornerTintPresetSnapshot(style: .vivid, accentHighTiles: false, softenInDarkMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.balanced)
        XCTAssertEqual(selected, .balanced)
        _ = pronouncedCard.body

        var didReset = false
        let banner = TileCornerTintPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
