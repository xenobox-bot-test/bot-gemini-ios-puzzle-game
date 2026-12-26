import XCTest
@testable import PuzzleGameCore

final class TileDropBouncePresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = TileDropBouncePresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .subtle)
        XCTAssertEqual(defaultSnapshot.effectiveBounceAmplitude(), 0.08, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveBounceAmplitude(tileValue: 512), 0.1, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveBounceAmplitude(isLowPowerMode: true), 0.04, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Subtle (scaled, eco)")

        let offSnapshot = TileDropBouncePresetSnapshot(
            style: .off,
            scaleWithTileValue: true,
            reduceInLowPowerMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveBounceAmplitude(tileValue: 2048, isLowPowerMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = TileDropBouncePresetSnapshot(
            style: .snappy,
            scaleWithTileValue: false,
            reduceInLowPowerMode: false
        )
        XCTAssertEqual(maxPlain.effectiveBounceAmplitude(tileValue: 2048, isLowPowerMode: true), 0.22, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Snappy")

        let maxScaled = TileDropBouncePresetSnapshot(
            style: .snappy,
            scaleWithTileValue: true,
            reduceInLowPowerMode: false
        )
        let scaledValue = maxScaled.effectiveBounceAmplitude(tileValue: 512)
        XCTAssertEqual(scaledValue, 0.275, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileDropBouncePresetController()
        XCTAssertFalse(controller.selectStyle(.subtle))
        XCTAssertFalse(controller.setScaleWithTileValue(true))
        XCTAssertFalse(controller.setReduceInLowPowerMode(true))

        XCTAssertTrue(controller.selectStyle(.springy))
        XCTAssertTrue(controller.setReduceInLowPowerMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Springy (scaled)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setScaleWithTileValue(false))
        XCTAssertFalse(controller.setReduceInLowPowerMode(true))
        XCTAssertTrue(controller.snapshot.scaleWithTileValue)
        XCTAssertFalse(controller.snapshot.reduceInLowPowerMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileDropBouncePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.tile_drop_bounce_preset.v1"
        let store = UserDefaultsTileDropBouncePresetStore(userDefaults: defaults, key: key)
        let controller = TileDropBouncePresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.snappy))
        XCTAssertTrue(controller.setScaleWithTileValue(false))
        let reloaded = TileDropBouncePresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.tile_drop_bounce_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = TileDropBouncePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setScaleWithTileValue(true))
        XCTAssertFalse(corrupted.setReduceInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileDropBouncePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: TileDropBouncePresetStore {
            func load() throws -> TileDropBouncePresetSnapshot {
                TileDropBouncePresetSnapshot()
            }
            func save(_ snapshot: TileDropBouncePresetSnapshot) throws {
                throw TileDropBouncePresetError.saveFailed
            }
            func clear() {}
        }

        let controller = TileDropBouncePresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.snappy))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileDropBouncePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = TileDropBouncePresetCardView(
            snapshot: TileDropBouncePresetSnapshot(style: .off, scaleWithTileValue: true, reduceInLowPowerMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Value Scale: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Low Power Cut: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile drop bounce: Off")
        _ = offCard.body

        let lightCard = TileDropBouncePresetCardView(
            snapshot: TileDropBouncePresetSnapshot(style: .subtle, scaleWithTileValue: true, reduceInLowPowerMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Value Scale: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Low Power Cut: Off")
        _ = lightCard.body

        var selected: TileDropBounceStyle?
        let pronouncedCard = TileDropBouncePresetCardView(
            snapshot: TileDropBouncePresetSnapshot(style: .snappy, scaleWithTileValue: false, reduceInLowPowerMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.springy)
        XCTAssertEqual(selected, .springy)
        _ = pronouncedCard.body

        var didReset = false
        let banner = TileDropBouncePresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
