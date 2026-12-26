import XCTest
@testable import PuzzleGameCore

final class TileFaceGrainPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = TileFaceGrainPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .fine)
        XCTAssertEqual(defaultSnapshot.effectiveGrainOpacity(), 0.06, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveGrainOpacity(isWarmTheme: true), 0.072, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveGrainOpacity(isLowPowerMode: true), 0.03, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Fine (warm-deepen, power-reduce)")

        let offSnapshot = TileFaceGrainPresetSnapshot(style: .off, deepenOnWarmTheme: true, reduceInLowPowerMode: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveGrainOpacity(isWarmTheme: true, isLowPowerMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = TileFaceGrainPresetSnapshot(style: .coarse, deepenOnWarmTheme: false, reduceInLowPowerMode: false)
        XCTAssertEqual(maxPlain.effectiveGrainOpacity(isWarmTheme: true, isLowPowerMode: true), 0.24, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Coarse")

        let maxScaled = TileFaceGrainPresetSnapshot(style: .coarse, deepenOnWarmTheme: true, reduceInLowPowerMode: false)
        let scaledValue = maxScaled.effectiveGrainOpacity(isWarmTheme: true)
        XCTAssertEqual(scaledValue, 0.288, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileFaceGrainPresetController()
        XCTAssertFalse(controller.selectStyle(.fine))
        XCTAssertFalse(controller.setDeepenOnWarmTheme(true))
        XCTAssertFalse(controller.setReduceInLowPowerMode(true))

        XCTAssertTrue(controller.selectStyle(.textured))
        XCTAssertTrue(controller.setReduceInLowPowerMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Textured (warm-deepen)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setDeepenOnWarmTheme(false))
        XCTAssertFalse(controller.setReduceInLowPowerMode(true))
        XCTAssertTrue(controller.snapshot.deepenOnWarmTheme)
        XCTAssertFalse(controller.snapshot.reduceInLowPowerMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileFaceGrainPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.tile_face_grain_preset.v1"
        let store = UserDefaultsTileFaceGrainPresetStore(userDefaults: defaults, key: key)
        let controller = TileFaceGrainPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.coarse))
        XCTAssertTrue(controller.setDeepenOnWarmTheme(false))
        let reloaded = TileFaceGrainPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.tile_face_grain_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = TileFaceGrainPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setDeepenOnWarmTheme(true))
        XCTAssertFalse(corrupted.setReduceInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileFaceGrainPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: TileFaceGrainPresetStore {
            func load() throws -> TileFaceGrainPresetSnapshot { TileFaceGrainPresetSnapshot() }
            func save(_ snapshot: TileFaceGrainPresetSnapshot) throws { throw TileFaceGrainPresetError.saveFailed }
            func clear() {}
        }

        let controller = TileFaceGrainPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.coarse))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileFaceGrainPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = TileFaceGrainPresetCardView(
            snapshot: TileFaceGrainPresetSnapshot(style: .off, deepenOnWarmTheme: true, reduceInLowPowerMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Warm Deepen: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Power Reduce: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile face grain: Off")
        _ = offCard.body

        let lightCard = TileFaceGrainPresetCardView(
            snapshot: TileFaceGrainPresetSnapshot(style: .fine, deepenOnWarmTheme: true, reduceInLowPowerMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Warm Deepen: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Power Reduce: Off")
        _ = lightCard.body

        var selected: TileFaceGrainStyle?
        let pronouncedCard = TileFaceGrainPresetCardView(
            snapshot: TileFaceGrainPresetSnapshot(style: .coarse, deepenOnWarmTheme: false, reduceInLowPowerMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.textured)
        XCTAssertEqual(selected, .textured)
        _ = pronouncedCard.body

        var didReset = false
        let banner = TileFaceGrainPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
