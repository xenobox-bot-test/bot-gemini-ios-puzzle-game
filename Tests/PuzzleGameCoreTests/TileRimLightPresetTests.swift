import XCTest
@testable import PuzzleGameCore

final class TileRimLightPresetTests: XCTestCase {
    func testSnapshotOpacityGuardsAndStatusLabels() {
        let defaultSnapshot = TileRimLightPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.intensity, .soft)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(), 0.16, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isLowPowerMode: true), 0.08, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Soft (top-edge, power-safe)")

        let offSnapshot = TileRimLightPresetSnapshot(
            intensity: .off,
            topEdgeFocus: true,
            dimInLowPowerMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveOpacity(), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let brightPlain = TileRimLightPresetSnapshot(
            intensity: .bright,
            topEdgeFocus: false,
            dimInLowPowerMode: false
        )
        XCTAssertEqual(brightPlain.effectiveOpacity(isLowPowerMode: true), 0.45, accuracy: 0.0001)
        XCTAssertEqual(brightPlain.statusLabel, "Bright")
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileRimLightPresetController()
        XCTAssertFalse(controller.selectIntensity(.soft))
        XCTAssertFalse(controller.setTopEdgeFocus(true))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))

        XCTAssertTrue(controller.selectIntensity(.medium))
        XCTAssertTrue(controller.setDimInLowPowerMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Medium (top-edge)")

        XCTAssertTrue(controller.selectIntensity(.off))
        XCTAssertFalse(controller.setTopEdgeFocus(false))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))
        XCTAssertTrue(controller.snapshot.topEdgeFocus)
        XCTAssertFalse(controller.snapshot.dimInLowPowerMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileRimLightPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.tile_rim_light_preset.v1"
        let store = UserDefaultsTileRimLightPresetStore(userDefaults: defaults, key: key)
        let controller = TileRimLightPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectIntensity(.bright))
        XCTAssertTrue(controller.setTopEdgeFocus(false))
        let reloaded = TileRimLightPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-tile-rim-light".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = TileRimLightPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectIntensity(.off))
        XCTAssertFalse(corrupted.setTopEdgeFocus(true))
        XCTAssertFalse(corrupted.setDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileRimLightPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: TileRimLightPresetStore {
            func load() throws -> TileRimLightPresetSnapshot {
                TileRimLightPresetSnapshot()
            }
            func save(_ snapshot: TileRimLightPresetSnapshot) throws {
                throw TileRimLightPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = TileRimLightPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectIntensity(.bright))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileRimLightPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = TileRimLightPresetCardView(
            snapshot: TileRimLightPresetSnapshot(intensity: .off, topEdgeFocus: true, dimInLowPowerMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.topEdgeButtonLabel, "Top Edge: Disabled")
        XCTAssertEqual(offCard.powerSafeButtonLabel, "Power Safe: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile rim light: Off")
        _ = offCard.body

        let gentleCard = TileRimLightPresetCardView(
            snapshot: TileRimLightPresetSnapshot(intensity: .soft, topEdgeFocus: true, dimInLowPowerMode: false)
        )
        XCTAssertEqual(gentleCard.visualState, .gentle)
        XCTAssertEqual(gentleCard.topEdgeButtonLabel, "Top Edge: On")
        XCTAssertEqual(gentleCard.powerSafeButtonLabel, "Power Safe: Off")
        _ = gentleCard.body

        var selected: TileRimLightIntensity?
        let crispCard = TileRimLightPresetCardView(
            snapshot: TileRimLightPresetSnapshot(intensity: .bright, topEdgeFocus: false, dimInLowPowerMode: true),
            onSelectIntensity: { selected = $0 }
        )
        XCTAssertEqual(crispCard.visualState, .crisp)
        crispCard.onSelectIntensity?(.medium)
        XCTAssertEqual(selected, .medium)
        _ = crispCard.body

        var didReset = false
        let banner = TileRimLightPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
