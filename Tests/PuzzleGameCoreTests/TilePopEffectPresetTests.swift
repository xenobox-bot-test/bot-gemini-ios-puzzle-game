import Foundation
import XCTest
@testable import PuzzleGameCore

final class TilePopEffectPresetTests: XCTestCase {
    func testSnapshotPeakScaleGuardsAndStatusLabels() {
        let defaultSnapshot = TilePopEffectPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.effect, .subtle)
        XCTAssertTrue(defaultSnapshot.scaleWithCombo)
        XCTAssertTrue(defaultSnapshot.respectReduceMotion)
        XCTAssertEqual(defaultSnapshot.effectivePeakScale(forComboCount: 0), 1.06, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectivePeakScale(forComboCount: 3), 1.078, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectivePeakScale(forComboCount: -2), 1.06, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectivePeakScale(forComboCount: 10), 1.096, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectivePeakScale(forComboCount: 2, intensity: -0.5), 1.0)
        XCTAssertEqual(defaultSnapshot.effectivePeakScale(forComboCount: 2, intensity: .nan), 1.0)
        XCTAssertEqual(defaultSnapshot.effectivePeakScale(forComboCount: 2, intensity: .infinity), 1.0)
        XCTAssertEqual(defaultSnapshot.effectivePeakScale(forComboCount: 2, intensity: -.infinity), 1.0)
        XCTAssertEqual(defaultSnapshot.effectivePeakScale(forComboCount: 2, intensity: 0.0), 1.0)
        XCTAssertEqual(defaultSnapshot.effectivePeakScale(forComboCount: 2, intensity: 1.0, isReduceMotionEnabled: true), 1.0)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Subtle (combo, motion-safe)")

        let none = TilePopEffectPresetSnapshot(effect: .none, scaleWithCombo: true, respectReduceMotion: true)
        XCTAssertFalse(none.isAnimated)
        XCTAssertEqual(none.effectivePeakScale(forComboCount: 5), 1.0)
        XCTAssertEqual(none.statusLabel, "None")

        let rawElastic = TilePopEffectPresetSnapshot(effect: .elastic, scaleWithCombo: false, respectReduceMotion: false)
        XCTAssertEqual(rawElastic.effectivePeakScale(forComboCount: 5, intensity: 1.0, isReduceMotionEnabled: true), 1.22, accuracy: 0.001)
        XCTAssertEqual(rawElastic.statusLabel, "Elastic")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = TilePopEffectPresetController()
        XCTAssertFalse(controller.selectEffect(.subtle))
        XCTAssertFalse(controller.setScaleWithCombo(true))
        XCTAssertFalse(controller.setRespectReduceMotion(true))

        XCTAssertTrue(controller.selectEffect(.bounce))
        XCTAssertTrue(controller.setRespectReduceMotion(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Bounce (combo)")

        XCTAssertTrue(controller.selectEffect(.none))
        XCTAssertFalse(controller.setScaleWithCombo(false))
        XCTAssertFalse(controller.setRespectReduceMotion(true))
        XCTAssertTrue(controller.snapshot.scaleWithCombo)
        XCTAssertFalse(controller.snapshot.respectReduceMotion)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TilePopEffectPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_pop_effect_preset.v1"

        let store = UserDefaultsTilePopEffectPresetStore(userDefaults: defaults, key: key)
        let controller = TilePopEffectPresetController(store: store)
        XCTAssertTrue(controller.selectEffect(.elastic))
        XCTAssertTrue(controller.setScaleWithCombo(false))

        let reloaded = TilePopEffectPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.effect, .elastic)
        XCTAssertFalse(reloaded.snapshot.scaleWithCombo)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = TilePopEffectPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectEffect(.none))
        XCTAssertFalse(corrupted.setScaleWithCombo(true))
        XCTAssertFalse(corrupted.setRespectReduceMotion(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TilePopEffectPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTilePopEffectPresetStore: TilePopEffectPresetStore {
            private(set) var clearCount = 0
            private let snapshot = TilePopEffectPresetSnapshot()

            func load() throws -> TilePopEffectPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TilePopEffectPresetSnapshot) throws {
                throw TilePopEffectPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTilePopEffectPresetStore()
        let controller = TilePopEffectPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectEffect(.elastic))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TilePopEffectPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let noneCard = TilePopEffectPresetCardView(
            snapshot: TilePopEffectPresetSnapshot(effect: .none, scaleWithCombo: true, respectReduceMotion: true)
        )
        XCTAssertEqual(noneCard.visualState, .still)
        XCTAssertEqual(noneCard.comboScaleButtonLabel, "Combo Scale: Disabled")
        XCTAssertEqual(noneCard.motionSafeButtonLabel, "Motion Safe: Disabled")
        XCTAssertEqual(noneCard.accessibilitySummary, "Tile pop effect: None")
        _ = noneCard.body

        let gentleCard = TilePopEffectPresetCardView(
            snapshot: TilePopEffectPresetSnapshot(effect: .subtle)
        )
        XCTAssertEqual(gentleCard.visualState, .gentle)
        XCTAssertEqual(gentleCard.comboScaleButtonLabel, "Combo Scale: Off")
        XCTAssertEqual(gentleCard.motionSafeButtonLabel, "Motion Safe: On")
        _ = gentleCard.body

        var selectedEffect: TilePopEffectOption?
        var toggledCombo = false
        var toggledMotion = false
        let bounceCard = TilePopEffectPresetCardView(
            snapshot: TilePopEffectPresetSnapshot(effect: .bounce, scaleWithCombo: true, respectReduceMotion: true),
            onSelectEffect: { selectedEffect = $0 },
            onToggleScaleWithCombo: { toggledCombo = true },
            onToggleRespectReduceMotion: { toggledMotion = true }
        )
        XCTAssertEqual(bounceCard.visualState, .lively)
        XCTAssertEqual(bounceCard.comboScaleButtonLabel, "Combo Scale: On")
        XCTAssertEqual(bounceCard.motionSafeButtonLabel, "Motion Safe: On")
        XCTAssertTrue(bounceCard.accessibilitySummary.contains("Combo scaling enabled"))
        XCTAssertTrue(bounceCard.accessibilitySummary.contains("Reduce motion respected"))
        bounceCard.onSelectEffect?(.elastic)
        bounceCard.onToggleScaleWithCombo?()
        bounceCard.onToggleRespectReduceMotion?()
        XCTAssertEqual(selectedEffect, .elastic)
        XCTAssertTrue(toggledCombo)
        XCTAssertTrue(toggledMotion)
        _ = bounceCard.body

        var didReset = false
        let errorBanner = TilePopEffectPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
