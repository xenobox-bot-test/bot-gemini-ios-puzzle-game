import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileSoftGlowPresetTests: XCTestCase {
    func testStylesSnapshotAndEffectiveOpacity() {
        XCTAssertEqual(TileSoftGlowStyle.off.glowOpacity, 0.0)
        XCTAssertLessThan(TileSoftGlowStyle.off.glowOpacity, TileSoftGlowStyle.whisper.glowOpacity)
        XCTAssertLessThan(TileSoftGlowStyle.whisper.glowOpacity, TileSoftGlowStyle.mellow.glowOpacity)
        XCTAssertLessThan(TileSoftGlowStyle.mellow.glowOpacity, TileSoftGlowStyle.warm.glowOpacity)

        let defaultSnapshot = TileSoftGlowPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .whisper)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertTrue(defaultSnapshot.boostOnHighTile)
        XCTAssertTrue(defaultSnapshot.softenInNightMode)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Whisper (high-tile-boost, night-soften)")
        XCTAssertEqual(defaultSnapshot.effectiveSoftGlowOpacity(), 0.05, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveSoftGlowOpacity(isHighValueTile: true), 0.0625, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveSoftGlowOpacity(isNightMode: true), 0.0325, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveSoftGlowOpacity(isHighValueTile: true, isNightMode: true), 0.040625, accuracy: 0.0001)

        let offSnapshot = TileSoftGlowPresetSnapshot(style: .off, boostOnHighTile: true, softenInNightMode: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")
        XCTAssertEqual(offSnapshot.effectiveSoftGlowOpacity(isHighValueTile: true, isNightMode: true), 0.0)
    }

    func testControllerTransitionsAndDisabledGuards() {
        let controller = TileSoftGlowPresetController()
        XCTAssertFalse(controller.selectStyle(.whisper))
        XCTAssertFalse(controller.setBoostOnHighTile(true))
        XCTAssertFalse(controller.setSoftenInNightMode(true))

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setBoostOnHighTile(false))
        XCTAssertFalse(controller.setSoftenInNightMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Off")

        XCTAssertTrue(controller.selectStyle(.warm))
        XCTAssertTrue(controller.setBoostOnHighTile(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Warm (night-soften)")
        XCTAssertTrue(controller.setSoftenInNightMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Warm")
        XCTAssertEqual(controller.snapshot.effectiveSoftGlowOpacity(isHighValueTile: true, isNightMode: true), 0.22, accuracy: 0.0001)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileSoftGlowPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_soft_glow_preset.v1"

        let store = UserDefaultsTileSoftGlowPresetStore(userDefaults: defaults, key: key)
        let controller = TileSoftGlowPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.mellow))
        XCTAssertTrue(controller.setBoostOnHighTile(false))

        let reloaded = TileSoftGlowPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .mellow)
        XCTAssertFalse(reloaded.snapshot.boostOnHighTile)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"style":"ultra","boostOnHighTile":true,"softenInNightMode":true}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = TileSoftGlowPresetController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectStyle(.warm))
            XCTAssertFalse(corrupted.setBoostOnHighTile(true))
            XCTAssertFalse(corrupted.setSoftenInNightMode(false))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, TileSoftGlowPresetSnapshot())
        }
    }

    func testSaveFailurePreservesPreviousSnapshot() {
        final class FailingSaveStore: TileSoftGlowPresetStore {
            func load() throws -> TileSoftGlowPresetSnapshot {
                TileSoftGlowPresetSnapshot()
            }
            func save(_ snapshot: TileSoftGlowPresetSnapshot) throws {
                throw TileSoftGlowPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = TileSoftGlowPresetController(store: FailingSaveStore())
        XCTAssertFalse(controller.selectStyle(.warm))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileSoftGlowPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = TileSoftGlowPresetCardView(
            snapshot: TileSoftGlowPresetSnapshot(style: .off, boostOnHighTile: true, softenInNightMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "High Tile Boost: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Night Soften: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile soft glow: Off")
        _ = offCard.body

        let gentleCard = TileSoftGlowPresetCardView(
            snapshot: TileSoftGlowPresetSnapshot(style: .whisper, boostOnHighTile: true, softenInNightMode: false)
        )
        XCTAssertEqual(gentleCard.visualState, .gentle)
        XCTAssertEqual(gentleCard.firstToggleButtonLabel, "High Tile Boost: On")
        XCTAssertEqual(gentleCard.secondToggleButtonLabel, "Night Soften: Off")
        _ = gentleCard.body

        var selectedStyle: TileSoftGlowStyle?
        var toggledBoost = false
        var toggledNight = false
        let luminousCard = TileSoftGlowPresetCardView(
            snapshot: TileSoftGlowPresetSnapshot(style: .warm, boostOnHighTile: true, softenInNightMode: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleBoostOnHighTile: { toggledBoost = true },
            onToggleSoftenInNightMode: { toggledNight = true }
        )
        XCTAssertEqual(luminousCard.visualState, .luminous)
        XCTAssertTrue(luminousCard.accessibilitySummary.contains("High tile boost enabled"))
        XCTAssertTrue(luminousCard.accessibilitySummary.contains("Night soften enabled"))
        luminousCard.onSelectStyle?(.mellow)
        luminousCard.onToggleBoostOnHighTile?()
        luminousCard.onToggleSoftenInNightMode?()
        XCTAssertEqual(selectedStyle, .mellow)
        XCTAssertTrue(toggledBoost)
        XCTAssertTrue(toggledNight)
        _ = luminousCard.body

        var didReset = false
        let errorBanner = TileSoftGlowPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
