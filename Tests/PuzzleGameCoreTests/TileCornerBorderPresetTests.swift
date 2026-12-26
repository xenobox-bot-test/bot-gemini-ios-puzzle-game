import XCTest
@testable import PuzzleGameCore

final class TileCornerBorderPresetTests: XCTestCase {
    func testSnapshotStrokeWidthGuardsAndStatusLabels() {
        let defaultSnapshot = TileCornerBorderPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .hairline)
        XCTAssertEqual(defaultSnapshot.effectiveStrokeWidth(), 0.5, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveStrokeWidth(isDarkMode: true), 0.35, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Hairline (dark-muted)")

        let offSnapshot = TileCornerBorderPresetSnapshot(
            style: .off,
            highTilesOnly: true,
            muteInDarkMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveStrokeWidth(tileValue: 512), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let highOnly = TileCornerBorderPresetSnapshot(
            style: .subtle,
            highTilesOnly: true,
            muteInDarkMode: false
        )
        XCTAssertEqual(highOnly.effectiveStrokeWidth(tileValue: 64), 0.0, accuracy: 0.0001)
        XCTAssertEqual(highOnly.effectiveStrokeWidth(tileValue: 128), 1.0, accuracy: 0.0001)
        XCTAssertEqual(highOnly.statusLabel, "Subtle (high-tiles-only)")

        let plain = TileCornerBorderPresetSnapshot(
            style: .defined,
            highTilesOnly: false,
            muteInDarkMode: false
        )
        XCTAssertEqual(plain.statusLabel, "Defined")
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileCornerBorderPresetController()
        XCTAssertFalse(controller.selectStyle(.hairline))
        XCTAssertFalse(controller.setHighTilesOnly(false))
        XCTAssertFalse(controller.setMuteInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.subtle))
        XCTAssertTrue(controller.setHighTilesOnly(true))
        XCTAssertTrue(controller.setMuteInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Subtle (high-tiles-only)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setHighTilesOnly(false))
        XCTAssertFalse(controller.setMuteInDarkMode(true))
        XCTAssertTrue(controller.snapshot.highTilesOnly)
        XCTAssertFalse(controller.snapshot.muteInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileCornerBorderPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.tile_corner_border_preset.v1"
        let store = UserDefaultsTileCornerBorderPresetStore(userDefaults: defaults, key: key)
        let controller = TileCornerBorderPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.defined))
        XCTAssertTrue(controller.setHighTilesOnly(true))
        let reloaded = TileCornerBorderPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-tile-corner-border".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = TileCornerBorderPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setHighTilesOnly(false))
        XCTAssertFalse(corrupted.setMuteInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileCornerBorderPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: TileCornerBorderPresetStore {
            func load() throws -> TileCornerBorderPresetSnapshot {
                TileCornerBorderPresetSnapshot()
            }
            func save(_ snapshot: TileCornerBorderPresetSnapshot) throws {
                throw TileCornerBorderPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = TileCornerBorderPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.defined))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileCornerBorderPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = TileCornerBorderPresetCardView(
            snapshot: TileCornerBorderPresetSnapshot(style: .off, highTilesOnly: true, muteInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.highTilesButtonLabel, "High Tiles: Disabled")
        XCTAssertEqual(offCard.darkMuteButtonLabel, "Dark Mute: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile corner border: Off")
        _ = offCard.body

        let lightCard = TileCornerBorderPresetCardView(
            snapshot: TileCornerBorderPresetSnapshot(style: .hairline, highTilesOnly: false, muteInDarkMode: true)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.highTilesButtonLabel, "High Tiles: Off")
        XCTAssertEqual(lightCard.darkMuteButtonLabel, "Dark Mute: On")
        _ = lightCard.body

        var selected: TileCornerBorderStyle?
        let strongCard = TileCornerBorderPresetCardView(
            snapshot: TileCornerBorderPresetSnapshot(style: .defined, highTilesOnly: true, muteInDarkMode: false),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(strongCard.visualState, .strong)
        strongCard.onSelectStyle?(.subtle)
        XCTAssertEqual(selected, .subtle)
        _ = strongCard.body

        var didReset = false
        let banner = TileCornerBorderPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
