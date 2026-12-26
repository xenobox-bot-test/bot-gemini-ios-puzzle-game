import XCTest
@testable import PuzzleGameCore

final class TileFrostTintPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = TileFrostTintPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .mist)
        XCTAssertEqual(defaultSnapshot.effectiveFrostOpacity(), 0.12, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveFrostOpacity(tileValue: 512), 0.138, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveFrostOpacity(isDarkMode: true), 0.072, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Mist (high-boost, dark-soft)")

        let offSnapshot = TileFrostTintPresetSnapshot(
            style: .off,
            emphasizeHighTiles: true,
            softenInDarkMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveFrostOpacity(tileValue: 2048, isDarkMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = TileFrostTintPresetSnapshot(
            style: .glazed,
            emphasizeHighTiles: false,
            softenInDarkMode: false
        )
        XCTAssertEqual(maxPlain.effectiveFrostOpacity(tileValue: 2048, isDarkMode: true), 0.38, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Glazed")

        let maxScaled = TileFrostTintPresetSnapshot(
            style: .glazed,
            emphasizeHighTiles: true,
            softenInDarkMode: false
        )
        let scaledValue = maxScaled.effectiveFrostOpacity(tileValue: 512)
        XCTAssertEqual(scaledValue, 0.437, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileFrostTintPresetController()
        XCTAssertFalse(controller.selectStyle(.mist))
        XCTAssertFalse(controller.setEmphasizeHighTiles(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.frosted))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Frosted (high-boost)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setEmphasizeHighTiles(false))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertTrue(controller.snapshot.emphasizeHighTiles)
        XCTAssertFalse(controller.snapshot.softenInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileFrostTintPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.tile_frost_tint_preset.v1"
        let store = UserDefaultsTileFrostTintPresetStore(userDefaults: defaults, key: key)
        let controller = TileFrostTintPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.glazed))
        XCTAssertTrue(controller.setEmphasizeHighTiles(false))
        let reloaded = TileFrostTintPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.tile_frost_tint_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = TileFrostTintPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setEmphasizeHighTiles(true))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileFrostTintPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: TileFrostTintPresetStore {
            func load() throws -> TileFrostTintPresetSnapshot {
                TileFrostTintPresetSnapshot()
            }
            func save(_ snapshot: TileFrostTintPresetSnapshot) throws {
                throw TileFrostTintPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = TileFrostTintPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.glazed))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileFrostTintPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = TileFrostTintPresetCardView(
            snapshot: TileFrostTintPresetSnapshot(style: .off, emphasizeHighTiles: true, softenInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "High Tile Boost: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile frost tint: Off")
        _ = offCard.body

        let lightCard = TileFrostTintPresetCardView(
            snapshot: TileFrostTintPresetSnapshot(style: .mist, emphasizeHighTiles: true, softenInDarkMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "High Tile Boost: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Dark Soft: Off")
        _ = lightCard.body

        var selected: TileFrostTintStyle?
        let pronouncedCard = TileFrostTintPresetCardView(
            snapshot: TileFrostTintPresetSnapshot(style: .glazed, emphasizeHighTiles: false, softenInDarkMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.frosted)
        XCTAssertEqual(selected, .frosted)
        _ = pronouncedCard.body

        var didReset = false
        let banner = TileFrostTintPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
