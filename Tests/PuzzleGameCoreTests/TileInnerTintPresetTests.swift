import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileInnerTintPresetTests: XCTestCase {
    func testStylesSnapshotAndEffectiveOpacity() {
        XCTAssertEqual(TileInnerTintStyle.off.tintOpacity, 0.0)
        XCTAssertLessThan(TileInnerTintStyle.off.tintOpacity, TileInnerTintStyle.whisper.tintOpacity)
        XCTAssertLessThan(TileInnerTintStyle.whisper.tintOpacity, TileInnerTintStyle.cool.tintOpacity)
        XCTAssertLessThan(TileInnerTintStyle.cool.tintOpacity, TileInnerTintStyle.deep.tintOpacity)

        let defaultSnapshot = TileInnerTintPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .whisper)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertTrue(defaultSnapshot.boostOnMerge)
        XCTAssertTrue(defaultSnapshot.softenInLightMode)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Whisper (merge-boost, light-soften)")
        XCTAssertEqual(defaultSnapshot.effectiveInnerTintOpacity(), 0.05, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveInnerTintOpacity(isMergedTile: true), 0.0625, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveInnerTintOpacity(isLightMode: true), 0.0325, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveInnerTintOpacity(isMergedTile: true, isLightMode: true), 0.040625, accuracy: 0.0001)

        let offSnapshot = TileInnerTintPresetSnapshot(style: .off, boostOnMerge: true, softenInLightMode: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")
        XCTAssertEqual(offSnapshot.effectiveInnerTintOpacity(isMergedTile: true, isLightMode: true), 0.0)
    }

    func testControllerTransitionsAndDisabledGuards() {
        let controller = TileInnerTintPresetController()
        XCTAssertFalse(controller.selectStyle(.whisper))
        XCTAssertFalse(controller.setBoostOnMerge(true))
        XCTAssertFalse(controller.setSoftenInLightMode(true))

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setBoostOnMerge(false))
        XCTAssertFalse(controller.setSoftenInLightMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Off")

        XCTAssertTrue(controller.selectStyle(.deep))
        XCTAssertTrue(controller.setBoostOnMerge(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Deep (light-soften)")
        XCTAssertTrue(controller.setSoftenInLightMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Deep")
        XCTAssertEqual(controller.snapshot.effectiveInnerTintOpacity(isMergedTile: true, isLightMode: true), 0.22, accuracy: 0.0001)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileInnerTintPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_inner_tint_preset.v1"

        let store = UserDefaultsTileInnerTintPresetStore(userDefaults: defaults, key: key)
        let controller = TileInnerTintPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.cool))
        XCTAssertTrue(controller.setBoostOnMerge(false))

        let reloaded = TileInnerTintPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .cool)
        XCTAssertFalse(reloaded.snapshot.boostOnMerge)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"style":"ultra","boostOnMerge":true,"softenInLightMode":true}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = TileInnerTintPresetController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectStyle(.deep))
            XCTAssertFalse(corrupted.setBoostOnMerge(true))
            XCTAssertFalse(corrupted.setSoftenInLightMode(false))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, TileInnerTintPresetSnapshot())
        }
    }

    func testSaveFailurePreservesPreviousSnapshot() {
        final class FailingSaveStore: TileInnerTintPresetStore {
            func load() throws -> TileInnerTintPresetSnapshot {
                TileInnerTintPresetSnapshot()
            }
            func save(_ snapshot: TileInnerTintPresetSnapshot) throws {
                throw TileInnerTintPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = TileInnerTintPresetController(store: FailingSaveStore())
        XCTAssertFalse(controller.selectStyle(.deep))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileInnerTintPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = TileInnerTintPresetCardView(
            snapshot: TileInnerTintPresetSnapshot(style: .off, boostOnMerge: true, softenInLightMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Merge Boost: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Light Soften: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile inner tint: Off")
        _ = offCard.body

        let lightCard = TileInnerTintPresetCardView(
            snapshot: TileInnerTintPresetSnapshot(style: .whisper, boostOnMerge: true, softenInLightMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Merge Boost: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Light Soften: Off")
        _ = lightCard.body

        var selectedStyle: TileInnerTintStyle?
        var toggledMerge = false
        var toggledLight = false
        let richCard = TileInnerTintPresetCardView(
            snapshot: TileInnerTintPresetSnapshot(style: .deep, boostOnMerge: true, softenInLightMode: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleBoostOnMerge: { toggledMerge = true },
            onToggleSoftenInLightMode: { toggledLight = true }
        )
        XCTAssertEqual(richCard.visualState, .rich)
        XCTAssertTrue(richCard.accessibilitySummary.contains("Merge boost enabled"))
        XCTAssertTrue(richCard.accessibilitySummary.contains("Light soften enabled"))
        richCard.onSelectStyle?(.cool)
        richCard.onToggleBoostOnMerge?()
        richCard.onToggleSoftenInLightMode?()
        XCTAssertEqual(selectedStyle, .cool)
        XCTAssertTrue(toggledMerge)
        XCTAssertTrue(toggledLight)
        _ = richCard.body

        var didReset = false
        let errorBanner = TileInnerTintPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
