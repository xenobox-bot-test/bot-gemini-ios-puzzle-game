import XCTest
@testable import PuzzleGameCore

final class TileInnerShadowPresetTests: XCTestCase {
    func testSnapshotOpacityGuardsAndStatusLabels() {
        let defaultSnapshot = TileInnerShadowPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.depth, .soft)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(), 0.14, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isDarkMode: true), 0.091, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Soft (bottom-edge, dark-soft)")

        let offSnapshot = TileInnerShadowPresetSnapshot(
            depth: .off,
            bottomEdgeOnly: true,
            softenInDarkMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveOpacity(), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let deepPlain = TileInnerShadowPresetSnapshot(
            depth: .deep,
            bottomEdgeOnly: false,
            softenInDarkMode: false
        )
        XCTAssertEqual(deepPlain.effectiveOpacity(isDarkMode: true), 0.36, accuracy: 0.0001)
        XCTAssertEqual(deepPlain.statusLabel, "Deep")
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileInnerShadowPresetController()
        XCTAssertFalse(controller.selectDepth(.soft))
        XCTAssertFalse(controller.setBottomEdgeOnly(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))

        XCTAssertTrue(controller.selectDepth(.medium))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Medium (bottom-edge)")

        XCTAssertTrue(controller.selectDepth(.off))
        XCTAssertFalse(controller.setBottomEdgeOnly(false))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertTrue(controller.snapshot.bottomEdgeOnly)
        XCTAssertFalse(controller.snapshot.softenInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileInnerShadowPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.tile_inner_shadow_preset.v1"
        let store = UserDefaultsTileInnerShadowPresetStore(userDefaults: defaults, key: key)
        let controller = TileInnerShadowPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectDepth(.deep))
        XCTAssertTrue(controller.setBottomEdgeOnly(false))
        let reloaded = TileInnerShadowPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-tile-inner-shadow".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = TileInnerShadowPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectDepth(.off))
        XCTAssertFalse(corrupted.setBottomEdgeOnly(true))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileInnerShadowPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: TileInnerShadowPresetStore {
            func load() throws -> TileInnerShadowPresetSnapshot {
                TileInnerShadowPresetSnapshot()
            }
            func save(_ snapshot: TileInnerShadowPresetSnapshot) throws {
                throw TileInnerShadowPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = TileInnerShadowPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectDepth(.deep))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileInnerShadowPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = TileInnerShadowPresetCardView(
            snapshot: TileInnerShadowPresetSnapshot(depth: .off, bottomEdgeOnly: true, softenInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.bottomEdgeButtonLabel, "Bottom Edge: Disabled")
        XCTAssertEqual(offCard.darkSoftButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile inner shadow: Off")
        _ = offCard.body

        let lightCard = TileInnerShadowPresetCardView(
            snapshot: TileInnerShadowPresetSnapshot(depth: .soft, bottomEdgeOnly: true, softenInDarkMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.bottomEdgeButtonLabel, "Bottom Edge: On")
        XCTAssertEqual(lightCard.darkSoftButtonLabel, "Dark Soft: Off")
        _ = lightCard.body

        var selected: TileInnerShadowDepth?
        let carvedCard = TileInnerShadowPresetCardView(
            snapshot: TileInnerShadowPresetSnapshot(depth: .deep, bottomEdgeOnly: false, softenInDarkMode: true),
            onSelectDepth: { selected = $0 }
        )
        XCTAssertEqual(carvedCard.visualState, .carved)
        carvedCard.onSelectDepth?(.medium)
        XCTAssertEqual(selected, .medium)
        _ = carvedCard.body

        var didReset = false
        let banner = TileInnerShadowPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
