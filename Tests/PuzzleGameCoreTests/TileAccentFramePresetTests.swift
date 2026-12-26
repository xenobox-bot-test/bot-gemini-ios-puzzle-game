import XCTest
@testable import PuzzleGameCore

final class TileAccentFramePresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = TileAccentFramePresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .fine)
        XCTAssertEqual(defaultSnapshot.effectiveFrameOpacity(), 0.12, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveFrameOpacity(tileValue: 512), 0.138, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveFrameOpacity(isDarkMode: true), 0.072, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Fine (high-boost, dark-soft)")

        let offSnapshot = TileAccentFramePresetSnapshot(
            style: .off,
            emphasizeHighTiles: true,
            softenInDarkMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveFrameOpacity(tileValue: 2048, isDarkMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = TileAccentFramePresetSnapshot(
            style: .doubleLine,
            emphasizeHighTiles: false,
            softenInDarkMode: false
        )
        XCTAssertEqual(maxPlain.effectiveFrameOpacity(tileValue: 2048, isDarkMode: true), 0.36, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Double Line")

        let maxScaled = TileAccentFramePresetSnapshot(
            style: .doubleLine,
            emphasizeHighTiles: true,
            softenInDarkMode: false
        )
        let scaledValue = maxScaled.effectiveFrameOpacity(tileValue: 512)
        XCTAssertEqual(scaledValue, 0.414, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileAccentFramePresetController()
        XCTAssertFalse(controller.selectStyle(.fine))
        XCTAssertFalse(controller.setEmphasizeHighTiles(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.bold))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Bold (high-boost)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setEmphasizeHighTiles(false))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertTrue(controller.snapshot.emphasizeHighTiles)
        XCTAssertFalse(controller.snapshot.softenInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileAccentFramePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.tile_accent_frame_preset.v1"
        let store = UserDefaultsTileAccentFramePresetStore(userDefaults: defaults, key: key)
        let controller = TileAccentFramePresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.doubleLine))
        XCTAssertTrue(controller.setEmphasizeHighTiles(false))
        let reloaded = TileAccentFramePresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.tile_accent_frame_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = TileAccentFramePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setEmphasizeHighTiles(true))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileAccentFramePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: TileAccentFramePresetStore {
            func load() throws -> TileAccentFramePresetSnapshot {
                TileAccentFramePresetSnapshot()
            }
            func save(_ snapshot: TileAccentFramePresetSnapshot) throws {
                throw TileAccentFramePresetError.saveFailed
            }
            func clear() {}
        }

        let controller = TileAccentFramePresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.doubleLine))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileAccentFramePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = TileAccentFramePresetCardView(
            snapshot: TileAccentFramePresetSnapshot(style: .off, emphasizeHighTiles: true, softenInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "High Tile Boost: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile accent frame: Off")
        _ = offCard.body

        let lightCard = TileAccentFramePresetCardView(
            snapshot: TileAccentFramePresetSnapshot(style: .fine, emphasizeHighTiles: true, softenInDarkMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "High Tile Boost: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Dark Soft: Off")
        _ = lightCard.body

        var selected: TileAccentFrameStyle?
        let pronouncedCard = TileAccentFramePresetCardView(
            snapshot: TileAccentFramePresetSnapshot(style: .doubleLine, emphasizeHighTiles: false, softenInDarkMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.bold)
        XCTAssertEqual(selected, .bold)
        _ = pronouncedCard.body

        var didReset = false
        let banner = TileAccentFramePresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
