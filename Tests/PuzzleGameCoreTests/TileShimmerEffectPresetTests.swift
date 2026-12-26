import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileShimmerEffectPresetTests: XCTestCase {
    func testSnapshotThresholdsGuardsAndStatusLabels() {
        let defaultSnapshot = TileShimmerEffectPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .subtle)
        XCTAssertTrue(defaultSnapshot.pauseForReduceMotion)
        XCTAssertFalse(defaultSnapshot.highlightMergedOnly)
        XCTAssertFalse(defaultSnapshot.shouldShimmer(forTileValue: 0))
        XCTAssertFalse(defaultSnapshot.shouldShimmer(forTileValue: 32))
        XCTAssertTrue(defaultSnapshot.shouldShimmer(forTileValue: 64))
        XCTAssertFalse(defaultSnapshot.shouldShimmer(forTileValue: 64, reduceMotionEnabled: true))
        XCTAssertEqual(defaultSnapshot.statusLabel, "Subtle (motion-safe)")

        let off = TileShimmerEffectPresetSnapshot(
            style: .off,
            pauseForReduceMotion: true,
            highlightMergedOnly: true
        )
        XCTAssertFalse(off.isEnabled)
        XCTAssertFalse(off.shouldShimmer(forTileValue: 2048, isNewlyMerged: true))
        XCTAssertEqual(off.statusLabel, "Off")

        let mergedRadiant = TileShimmerEffectPresetSnapshot(
            style: .radiant,
            pauseForReduceMotion: false,
            highlightMergedOnly: true
        )
        XCTAssertFalse(mergedRadiant.shouldShimmer(forTileValue: 128, isNewlyMerged: true))
        XCTAssertFalse(mergedRadiant.shouldShimmer(forTileValue: 256, isNewlyMerged: false))
        XCTAssertTrue(mergedRadiant.shouldShimmer(forTileValue: 256, isNewlyMerged: true, reduceMotionEnabled: true))
        XCTAssertEqual(mergedRadiant.statusLabel, "Radiant (merged-only)")

        let plainDiagonal = TileShimmerEffectPresetSnapshot(
            style: .diagonal,
            pauseForReduceMotion: false,
            highlightMergedOnly: false
        )
        XCTAssertEqual(plainDiagonal.statusLabel, "Diagonal")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = TileShimmerEffectPresetController()
        XCTAssertFalse(controller.selectStyle(.subtle))
        XCTAssertFalse(controller.setPauseForReduceMotion(true))
        XCTAssertFalse(controller.setHighlightMergedOnly(false))

        XCTAssertTrue(controller.selectStyle(.diagonal))
        XCTAssertTrue(controller.setHighlightMergedOnly(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Diagonal (motion-safe, merged-only)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setPauseForReduceMotion(false))
        XCTAssertFalse(controller.setHighlightMergedOnly(false))
        XCTAssertTrue(controller.snapshot.pauseForReduceMotion)
        XCTAssertTrue(controller.snapshot.highlightMergedOnly)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileShimmerEffectPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_shimmer_effect_preset.v1"

        let store = UserDefaultsTileShimmerEffectPresetStore(userDefaults: defaults, key: key)
        let controller = TileShimmerEffectPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.radiant))
        XCTAssertTrue(controller.setPauseForReduceMotion(false))

        let reloaded = TileShimmerEffectPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .radiant)
        XCTAssertFalse(reloaded.snapshot.pauseForReduceMotion)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = TileShimmerEffectPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setPauseForReduceMotion(true))
        XCTAssertFalse(corrupted.setHighlightMergedOnly(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileShimmerEffectPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTileShimmerEffectPresetStore: TileShimmerEffectPresetStore {
            private(set) var clearCount = 0
            private let snapshot = TileShimmerEffectPresetSnapshot()

            func load() throws -> TileShimmerEffectPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TileShimmerEffectPresetSnapshot) throws {
                throw TileShimmerEffectPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTileShimmerEffectPresetStore()
        let controller = TileShimmerEffectPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.radiant))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TileShimmerEffectPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = TileShimmerEffectPresetCardView(
            snapshot: TileShimmerEffectPresetSnapshot(style: .off, pauseForReduceMotion: true, highlightMergedOnly: true)
        )
        XCTAssertEqual(offCard.visualState, .hidden)
        XCTAssertEqual(offCard.motionSafeButtonLabel, "Motion-Safe: Disabled")
        XCTAssertEqual(offCard.mergedOnlyButtonLabel, "Merged Only: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile shimmer effect: Off")
        _ = offCard.body

        let subtleCard = TileShimmerEffectPresetCardView(
            snapshot: TileShimmerEffectPresetSnapshot(style: .subtle)
        )
        XCTAssertEqual(subtleCard.visualState, .soft)
        XCTAssertEqual(subtleCard.motionSafeButtonLabel, "Motion-Safe: On")
        XCTAssertEqual(subtleCard.mergedOnlyButtonLabel, "Merged Only: Off")
        _ = subtleCard.body

        var selectedStyle: TileShimmerEffectOption?
        var toggledMotion = false
        var toggledMerged = false
        let radiantCard = TileShimmerEffectPresetCardView(
            snapshot: TileShimmerEffectPresetSnapshot(style: .radiant, pauseForReduceMotion: true, highlightMergedOnly: true),
            onSelectStyle: { selectedStyle = $0 },
            onTogglePauseForReduceMotion: { toggledMotion = true },
            onToggleHighlightMergedOnly: { toggledMerged = true }
        )
        XCTAssertEqual(radiantCard.visualState, .vivid)
        XCTAssertEqual(radiantCard.motionSafeButtonLabel, "Motion-Safe: On")
        XCTAssertEqual(radiantCard.mergedOnlyButtonLabel, "Merged Only: On")
        XCTAssertTrue(radiantCard.accessibilitySummary.contains("Reduce Motion respected"))
        XCTAssertTrue(radiantCard.accessibilitySummary.contains("Merged tiles only"))
        radiantCard.onSelectStyle?(.diagonal)
        radiantCard.onTogglePauseForReduceMotion?()
        radiantCard.onToggleHighlightMergedOnly?()
        XCTAssertEqual(selectedStyle, .diagonal)
        XCTAssertTrue(toggledMotion)
        XCTAssertTrue(toggledMerged)
        _ = radiantCard.body

        var didReset = false
        let errorBanner = TileShimmerEffectPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
