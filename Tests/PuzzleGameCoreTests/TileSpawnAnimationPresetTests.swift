import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileSpawnAnimationPresetTests: XCTestCase {
    func testStylesSnapshotFallbacksAndEffectiveValues() {
        XCTAssertEqual(TileSpawnAnimationStyle.none.initialScale, 1.0)
        XCTAssertLessThan(TileSpawnAnimationStyle.pop.initialScale, TileSpawnAnimationStyle.slideUp.initialScale)
        XCTAssertLessThan(TileSpawnAnimationStyle.slideUp.initialScale, TileSpawnAnimationStyle.fade.initialScale)
        XCTAssertEqual(TileSpawnAnimationStyle.none.defaultDurationMilliseconds, 0)

        let defaultSnapshot = TileSpawnAnimationPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .pop)
        XCTAssertEqual(defaultSnapshot.durationMilliseconds, 140)
        XCTAssertFalse(defaultSnapshot.reduceMotionOverride)
        XCTAssertEqual(defaultSnapshot.effectiveStyle, .pop)
        XCTAssertEqual(defaultSnapshot.effectiveDurationMilliseconds, 140)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Pop (140ms)")

        let invalidDuration = TileSpawnAnimationPresetSnapshot(style: .fade, durationMilliseconds: 999)
        XCTAssertEqual(invalidDuration.durationMilliseconds, TileSpawnAnimationStyle.fade.defaultDurationMilliseconds)

        let reducedMotion = TileSpawnAnimationPresetSnapshot(style: .slideUp, durationMilliseconds: 220, reduceMotionOverride: true)
        XCTAssertEqual(reducedMotion.effectiveStyle, .none)
        XCTAssertEqual(reducedMotion.effectiveDurationMilliseconds, 0)
        XCTAssertEqual(reducedMotion.statusLabel, "Slide Up (reduced motion)")
    }

    func testControllerTransitionsAndBoundaries() {
        let controller = TileSpawnAnimationPresetController()
        XCTAssertFalse(controller.selectStyle(.pop))
        XCTAssertFalse(controller.selectDurationMilliseconds(140))
        XCTAssertFalse(controller.selectDurationMilliseconds(999))
        XCTAssertFalse(controller.setReduceMotionOverride(false))

        XCTAssertTrue(controller.selectStyle(.none))
        XCTAssertEqual(controller.snapshot.durationMilliseconds, 0)
        XCTAssertEqual(controller.snapshot.statusLabel, "None (0ms)")
        XCTAssertFalse(controller.selectDurationMilliseconds(220))
        XCTAssertEqual(controller.snapshot.durationMilliseconds, 0)
        XCTAssertFalse(controller.setReduceMotionOverride(true))
        XCTAssertFalse(controller.snapshot.reduceMotionOverride)

        XCTAssertTrue(controller.selectStyle(.fade))
        XCTAssertEqual(controller.snapshot.durationMilliseconds, TileSpawnAnimationStyle.fade.defaultDurationMilliseconds)
        XCTAssertEqual(controller.snapshot.statusLabel, "Fade (220ms)")

        XCTAssertTrue(controller.selectDurationMilliseconds(320))
        XCTAssertEqual(controller.snapshot.statusLabel, "Fade (320ms)")

        XCTAssertTrue(controller.setReduceMotionOverride(true))
        XCTAssertEqual(controller.snapshot.effectiveStyle, .none)
        XCTAssertEqual(controller.snapshot.effectiveDurationMilliseconds, 0)

        XCTAssertTrue(controller.setReduceMotionOverride(false))
        XCTAssertTrue(controller.selectDurationMilliseconds(0))
        XCTAssertEqual(controller.snapshot.statusLabel, "None (0ms)")
        XCTAssertTrue(controller.selectStyle(.fade))
        XCTAssertEqual(controller.snapshot.durationMilliseconds, TileSpawnAnimationStyle.fade.defaultDurationMilliseconds)
        XCTAssertEqual(controller.snapshot.statusLabel, "Fade (220ms)")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileSpawnAnimationPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_spawn_animation_preset.v1"

        let store = UserDefaultsTileSpawnAnimationPresetStore(userDefaults: defaults, key: key)
        let controller = TileSpawnAnimationPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.slideUp))
        XCTAssertTrue(controller.selectDurationMilliseconds(80))

        let reloaded = TileSpawnAnimationPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .slideUp)
        XCTAssertEqual(reloaded.snapshot.durationMilliseconds, 80)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"style":"bounce","durationMilliseconds":140,"reduceMotionOverride":false}"#.utf8),
            Data(#"{"style":"pop","durationMilliseconds":999,"reduceMotionOverride":false}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = TileSpawnAnimationPresetController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectStyle(.fade))
            XCTAssertFalse(corrupted.selectDurationMilliseconds(220))
            XCTAssertFalse(corrupted.setReduceMotionOverride(true))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, TileSpawnAnimationPresetSnapshot())
        }
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTileSpawnAnimationPresetStore: TileSpawnAnimationPresetStore {
            private(set) var clearCount = 0
            var errorToThrow: Error = TileSpawnAnimationPresetError.saveFailed
            private let snapshot = TileSpawnAnimationPresetSnapshot()

            func load() throws -> TileSpawnAnimationPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TileSpawnAnimationPresetSnapshot) throws {
                throw errorToThrow
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTileSpawnAnimationPresetStore()
        let controller = TileSpawnAnimationPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.fade))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        store.errorToThrow = NSError(domain: "TileSpawnAnimationPresetTests", code: 1)
        XCTAssertFalse(controller.selectDurationMilliseconds(220))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        XCTAssertFalse(controller.setReduceMotionOverride(true))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TileSpawnAnimationPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let instantCard = TileSpawnAnimationPresetCardView(
            snapshot: TileSpawnAnimationPresetSnapshot(style: .none, durationMilliseconds: 0, reduceMotionOverride: true)
        )
        XCTAssertEqual(instantCard.visualState, .instant)
        XCTAssertEqual(instantCard.snapshot.statusLabel, "None (0ms)")
        XCTAssertEqual(instantCard.reduceMotionButtonLabel, "Reduce Motion: Disabled")
        XCTAssertEqual(instantCard.accessibilitySummary, "Tile spawn animation: None (0ms)")
        _ = instantCard.body

        var selectedStyle: TileSpawnAnimationStyle?
        var selectedDuration: Int?
        var toggledReduceMotion = false
        let animatedCard = TileSpawnAnimationPresetCardView(
            snapshot: TileSpawnAnimationPresetSnapshot(style: .pop, durationMilliseconds: 140),
            onSelectStyle: { selectedStyle = $0 },
            onSelectDuration: { selectedDuration = $0 },
            onToggleReduceMotion: { toggledReduceMotion = true }
        )
        XCTAssertEqual(animatedCard.visualState, .animated)
        XCTAssertTrue(animatedCard.accessibilitySummary.contains("Pop (140ms)"))
        animatedCard.onSelectStyle?(.slideUp)
        animatedCard.onSelectDuration?(320)
        animatedCard.onToggleReduceMotion?()
        XCTAssertEqual(selectedStyle, .slideUp)
        XCTAssertEqual(selectedDuration, 320)
        XCTAssertTrue(toggledReduceMotion)
        _ = animatedCard.body

        let reducedCard = TileSpawnAnimationPresetCardView(
            snapshot: TileSpawnAnimationPresetSnapshot(style: .fade, durationMilliseconds: 220, reduceMotionOverride: true)
        )
        XCTAssertEqual(reducedCard.visualState, .reducedMotion)
        XCTAssertTrue(reducedCard.accessibilitySummary.contains("Reduce motion override enabled"))
        _ = reducedCard.body

        var didReset = false
        let errorBanner = TileSpawnAnimationPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
