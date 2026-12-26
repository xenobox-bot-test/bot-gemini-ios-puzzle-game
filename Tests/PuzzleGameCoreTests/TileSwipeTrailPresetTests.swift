import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileSwipeTrailPresetTests: XCTestCase {
    func testSnapshotDurationGuardsAndStatusLabels() {
        let defaultSnapshot = TileSwipeTrailPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .subtle)
        XCTAssertTrue(defaultSnapshot.respectReduceMotion)
        XCTAssertTrue(defaultSnapshot.fadeOnMerge)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.effectiveDurationMilliseconds(), 90)
        XCTAssertEqual(defaultSnapshot.effectiveDurationMilliseconds(reduceMotionEnabled: true), 0)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Subtle (motion-safe, fade)")

        let off = TileSwipeTrailPresetSnapshot(
            style: .off,
            respectReduceMotion: true,
            fadeOnMerge: true
        )
        XCTAssertFalse(off.isEnabled)
        XCTAssertEqual(off.effectiveDurationMilliseconds(), 0)
        XCTAssertEqual(off.statusLabel, "Off")

        let cometPlain = TileSwipeTrailPresetSnapshot(
            style: .comet,
            respectReduceMotion: false,
            fadeOnMerge: false
        )
        XCTAssertEqual(cometPlain.effectiveDurationMilliseconds(reduceMotionEnabled: true), 210)
        XCTAssertEqual(cometPlain.statusLabel, "Comet")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = TileSwipeTrailPresetController()
        XCTAssertFalse(controller.selectStyle(.subtle))
        XCTAssertFalse(controller.setRespectReduceMotion(true))
        XCTAssertFalse(controller.setFadeOnMerge(true))

        XCTAssertTrue(controller.selectStyle(.streak))
        XCTAssertTrue(controller.setFadeOnMerge(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Streak (motion-safe)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setRespectReduceMotion(false))
        XCTAssertFalse(controller.setFadeOnMerge(true))
        XCTAssertTrue(controller.snapshot.respectReduceMotion)
        XCTAssertFalse(controller.snapshot.fadeOnMerge)

        XCTAssertTrue(controller.selectStyle(.comet))
        XCTAssertTrue(controller.setRespectReduceMotion(false))
        XCTAssertFalse(controller.snapshot.respectReduceMotion)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileSwipeTrailPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_swipe_trail_preset.v1"

        let store = UserDefaultsTileSwipeTrailPresetStore(userDefaults: defaults, key: key)
        let controller = TileSwipeTrailPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.comet))
        XCTAssertTrue(controller.setRespectReduceMotion(false))

        let reloaded = TileSwipeTrailPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .comet)
        XCTAssertFalse(reloaded.snapshot.respectReduceMotion)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = TileSwipeTrailPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setRespectReduceMotion(true))
        XCTAssertFalse(corrupted.setFadeOnMerge(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileSwipeTrailPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTileSwipeTrailPresetStore: TileSwipeTrailPresetStore {
            private(set) var clearCount = 0
            private let snapshot = TileSwipeTrailPresetSnapshot()

            func load() throws -> TileSwipeTrailPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TileSwipeTrailPresetSnapshot) throws {
                throw TileSwipeTrailPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTileSwipeTrailPresetStore()
        let controller = TileSwipeTrailPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.streak))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TileSwipeTrailPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = TileSwipeTrailPresetCardView(
            snapshot: TileSwipeTrailPresetSnapshot(style: .off, respectReduceMotion: true, fadeOnMerge: true)
        )
        XCTAssertEqual(offCard.visualState, .none)
        XCTAssertEqual(offCard.motionSafeButtonLabel, "Motion-Safe: Disabled")
        XCTAssertEqual(offCard.fadeOnMergeButtonLabel, "Fade On Merge: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile swipe trail: Off")
        _ = offCard.body

        let subtleCard = TileSwipeTrailPresetCardView(
            snapshot: TileSwipeTrailPresetSnapshot(style: .subtle, respectReduceMotion: true, fadeOnMerge: false)
        )
        XCTAssertEqual(subtleCard.visualState, .soft)
        XCTAssertEqual(subtleCard.motionSafeButtonLabel, "Motion-Safe: On")
        XCTAssertEqual(subtleCard.fadeOnMergeButtonLabel, "Fade On Merge: Off")
        _ = subtleCard.body

        var selectedStyle: TileSwipeTrailOption?
        var toggledMotion = false
        var toggledFade = false
        let cometCard = TileSwipeTrailPresetCardView(
            snapshot: TileSwipeTrailPresetSnapshot(style: .comet, respectReduceMotion: true, fadeOnMerge: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleRespectReduceMotion: { toggledMotion = true },
            onToggleFadeOnMerge: { toggledFade = true }
        )
        XCTAssertEqual(cometCard.visualState, .dramatic)
        XCTAssertEqual(cometCard.motionSafeButtonLabel, "Motion-Safe: On")
        XCTAssertEqual(cometCard.fadeOnMergeButtonLabel, "Fade On Merge: On")
        XCTAssertTrue(cometCard.accessibilitySummary.contains("Reduce Motion respected"))
        XCTAssertTrue(cometCard.accessibilitySummary.contains("Fade on merge enabled"))
        cometCard.onSelectStyle?(.streak)
        cometCard.onToggleRespectReduceMotion?()
        cometCard.onToggleFadeOnMerge?()
        XCTAssertEqual(selectedStyle, .streak)
        XCTAssertTrue(toggledMotion)
        XCTAssertTrue(toggledFade)
        _ = cometCard.body

        var didReset = false
        let errorBanner = TileSwipeTrailPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
