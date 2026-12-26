import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileLabelWeightPresetTests: XCTestCase {
    func testSnapshotWeightGuardsAndStatusLabels() {
        let defaultSnapshot = TileLabelWeightPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.weight, .bold)
        XCTAssertTrue(defaultSnapshot.respectLegibilitySetting)
        XCTAssertFalse(defaultSnapshot.lightenHighValueTiles)
        XCTAssertEqual(defaultSnapshot.effectiveNumericWeight(tileValue: 64), 700)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Bold (legible)")

        let regularBoldText = TileLabelWeightPresetSnapshot(
            weight: .regular,
            respectLegibilitySetting: true,
            lightenHighValueTiles: false
        )
        XCTAssertEqual(regularBoldText.effectiveNumericWeight(tileValue: 4, boldTextEnabled: true), 700)

        let regularLightened = TileLabelWeightPresetSnapshot(
            weight: .regular,
            respectLegibilitySetting: false,
            lightenHighValueTiles: true
        )
        XCTAssertFalse(regularLightened.canLightenHighValueTiles)
        XCTAssertEqual(regularLightened.effectiveNumericWeight(tileValue: 1024), 400)
        XCTAssertEqual(regularLightened.statusLabel, "Regular")

        let heavyLightened = TileLabelWeightPresetSnapshot(
            weight: .heavy,
            respectLegibilitySetting: false,
            lightenHighValueTiles: true
        )
        XCTAssertEqual(heavyLightened.effectiveNumericWeight(tileValue: 2048), 700)
        XCTAssertEqual(heavyLightened.statusLabel, "Heavy (high-light)")

        let plain = TileLabelWeightPresetSnapshot(
            weight: .semibold,
            respectLegibilitySetting: false,
            lightenHighValueTiles: false
        )
        XCTAssertEqual(plain.statusLabel, "Semibold")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = TileLabelWeightPresetController()
        XCTAssertFalse(controller.selectWeight(.bold))
        XCTAssertFalse(controller.setRespectLegibilitySetting(true))
        XCTAssertFalse(controller.setLightenHighValueTiles(false))

        XCTAssertTrue(controller.selectWeight(.regular))
        XCTAssertTrue(controller.setRespectLegibilitySetting(false))
        XCTAssertFalse(controller.setLightenHighValueTiles(true))

        XCTAssertTrue(controller.selectWeight(.semibold))
        XCTAssertFalse(controller.setLightenHighValueTiles(true))

        XCTAssertTrue(controller.selectWeight(.heavy))
        XCTAssertTrue(controller.setLightenHighValueTiles(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Heavy (high-light)")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileLabelWeightPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_label_weight_preset.v1"

        let store = UserDefaultsTileLabelWeightPresetStore(userDefaults: defaults, key: key)
        let controller = TileLabelWeightPresetController(store: store)
        XCTAssertTrue(controller.selectWeight(.regular))
        XCTAssertTrue(controller.setRespectLegibilitySetting(false))

        let reloaded = TileLabelWeightPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.weight, .regular)
        XCTAssertFalse(reloaded.snapshot.respectLegibilitySetting)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = TileLabelWeightPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectWeight(.heavy))
        XCTAssertFalse(corrupted.setRespectLegibilitySetting(true))
        XCTAssertFalse(corrupted.setLightenHighValueTiles(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileLabelWeightPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTileLabelWeightPresetStore: TileLabelWeightPresetStore {
            private(set) var clearCount = 0
            private let snapshot = TileLabelWeightPresetSnapshot()

            func load() throws -> TileLabelWeightPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TileLabelWeightPresetSnapshot) throws {
                throw TileLabelWeightPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTileLabelWeightPresetStore()
        let controller = TileLabelWeightPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectWeight(.semibold))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TileLabelWeightPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let disabledLightenCard = TileLabelWeightPresetCardView(
            snapshot: TileLabelWeightPresetSnapshot(weight: .regular, respectLegibilitySetting: false, lightenHighValueTiles: true)
        )
        XCTAssertEqual(disabledLightenCard.lightenButtonLabel, "Lighten 1024+: Disabled")
        XCTAssertFalse(disabledLightenCard.accessibilitySummary.contains("High-value tiles lightened"))
        _ = disabledLightenCard.body

        let regularCard = TileLabelWeightPresetCardView(
            snapshot: TileLabelWeightPresetSnapshot(weight: .regular)
        )
        XCTAssertEqual(regularCard.visualState, .light)
        _ = regularCard.body

        let semiboldCard = TileLabelWeightPresetCardView(
            snapshot: TileLabelWeightPresetSnapshot(weight: .semibold)
        )
        XCTAssertEqual(semiboldCard.visualState, .medium)
        _ = semiboldCard.body

        var selectedWeight: TileLabelWeightOption?
        var toggledLegible = false
        var toggledLighten = false
        let heavyCard = TileLabelWeightPresetCardView(
            snapshot: TileLabelWeightPresetSnapshot(weight: .heavy, respectLegibilitySetting: true, lightenHighValueTiles: true),
            onSelectWeight: { selectedWeight = $0 },
            onToggleRespectLegibilitySetting: { toggledLegible = true },
            onToggleLightenHighValueTiles: { toggledLighten = true }
        )
        XCTAssertEqual(heavyCard.visualState, .strong)
        XCTAssertTrue(heavyCard.accessibilitySummary.contains("Bold Text legibility respected"))
        XCTAssertTrue(heavyCard.accessibilitySummary.contains("High-value tiles lightened"))
        heavyCard.onSelectWeight?(.bold)
        heavyCard.onToggleRespectLegibilitySetting?()
        heavyCard.onToggleLightenHighValueTiles?()
        XCTAssertEqual(selectedWeight, .bold)
        XCTAssertTrue(toggledLegible)
        XCTAssertTrue(toggledLighten)
        _ = heavyCard.body

        var didReset = false
        let errorBanner = TileLabelWeightPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
