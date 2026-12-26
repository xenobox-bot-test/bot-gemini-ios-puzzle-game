import XCTest
@testable import PuzzleGameCore

final class TileSpecularSheenPresetTests: XCTestCase {
    func testSnapshotOpacityGuardsAndStatusLabels() {
        let defaultSnapshot = TileSpecularSheenPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .satin)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(), 0.12, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(tileValue: 512), 0.138, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isDarkMode: true), 0.072, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Satin (scaled, dark-soft)")

        let offSnapshot = TileSpecularSheenPresetSnapshot(
            style: .off,
            followTileValue: true,
            softenInDarkMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveOpacity(tileValue: 1024), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let mirrorPlain = TileSpecularSheenPresetSnapshot(
            style: .mirror,
            followTileValue: false,
            softenInDarkMode: false
        )
        XCTAssertEqual(mirrorPlain.effectiveOpacity(tileValue: 1024, isDarkMode: true), 0.38, accuracy: 0.0001)
        XCTAssertEqual(mirrorPlain.statusLabel, "Mirror")

        let mirrorScaled = TileSpecularSheenPresetSnapshot(
            style: .mirror,
            followTileValue: true,
            softenInDarkMode: true
        )
        let scaledOpacity = mirrorScaled.effectiveOpacity(tileValue: 2048, isDarkMode: false)
        XCTAssertEqual(scaledOpacity, 0.437, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledOpacity, 0.0)
        XCTAssertLessThanOrEqual(scaledOpacity, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileSpecularSheenPresetController()
        XCTAssertFalse(controller.selectStyle(.satin))
        XCTAssertFalse(controller.setFollowTileValue(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.glossy))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Glossy (scaled)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setFollowTileValue(false))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertTrue(controller.snapshot.followTileValue)
        XCTAssertFalse(controller.snapshot.softenInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileSpecularSheenPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.tile_specular_sheen_preset.v1"
        let store = UserDefaultsTileSpecularSheenPresetStore(userDefaults: defaults, key: key)
        let controller = TileSpecularSheenPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.mirror))
        XCTAssertTrue(controller.setFollowTileValue(false))
        let reloaded = TileSpecularSheenPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-tile-specular-sheen".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = TileSpecularSheenPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setFollowTileValue(true))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileSpecularSheenPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: TileSpecularSheenPresetStore {
            func load() throws -> TileSpecularSheenPresetSnapshot {
                TileSpecularSheenPresetSnapshot()
            }
            func save(_ snapshot: TileSpecularSheenPresetSnapshot) throws {
                throw TileSpecularSheenPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = TileSpecularSheenPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.mirror))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileSpecularSheenPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = TileSpecularSheenPresetCardView(
            snapshot: TileSpecularSheenPresetSnapshot(style: .off, followTileValue: true, softenInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.followValueButtonLabel, "Value Scale: Disabled")
        XCTAssertEqual(offCard.darkSoftButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile specular sheen: Off")
        _ = offCard.body

        let softCard = TileSpecularSheenPresetCardView(
            snapshot: TileSpecularSheenPresetSnapshot(style: .satin, followTileValue: true, softenInDarkMode: false)
        )
        XCTAssertEqual(softCard.visualState, .soft)
        XCTAssertEqual(softCard.followValueButtonLabel, "Value Scale: On")
        XCTAssertEqual(softCard.darkSoftButtonLabel, "Dark Soft: Off")
        _ = softCard.body

        var selected: TileSpecularSheenStyle?
        let reflectiveCard = TileSpecularSheenPresetCardView(
            snapshot: TileSpecularSheenPresetSnapshot(style: .mirror, followTileValue: false, softenInDarkMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(reflectiveCard.visualState, .reflective)
        reflectiveCard.onSelectStyle?(.glossy)
        XCTAssertEqual(selected, .glossy)
        _ = reflectiveCard.body

        var didReset = false
        let banner = TileSpecularSheenPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
