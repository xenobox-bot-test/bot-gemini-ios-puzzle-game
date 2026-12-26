import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileMergePulsePresetTests: XCTestCase {
    func testSnapshotScaleGuardsAndStatusLabels() {
        let defaultSnapshot = TileMergePulsePresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .crisp)
        XCTAssertTrue(defaultSnapshot.respectReduceMotion)
        XCTAssertTrue(defaultSnapshot.emphasizeHighValueMerges)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.effectiveScaleFactor(mergedValue: 16), 1.12, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveScaleFactor(mergedValue: 256), 1.16, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveScaleFactor(mergedValue: 256, reduceMotionEnabled: true), 1.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Crisp (motion-safe, high-tile)")

        let off = TileMergePulsePresetSnapshot(
            style: .off,
            respectReduceMotion: true,
            emphasizeHighValueMerges: true
        )
        XCTAssertFalse(off.isEnabled)
        XCTAssertEqual(off.effectiveScaleFactor(mergedValue: 512), 1.0, accuracy: 0.0001)
        XCTAssertEqual(off.statusLabel, "Off")

        let boldPlain = TileMergePulsePresetSnapshot(
            style: .bold,
            respectReduceMotion: false,
            emphasizeHighValueMerges: false
        )
        XCTAssertEqual(boldPlain.effectiveScaleFactor(mergedValue: 512, reduceMotionEnabled: true), 1.18, accuracy: 0.0001)
        XCTAssertEqual(boldPlain.statusLabel, "Bold")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = TileMergePulsePresetController()
        XCTAssertFalse(controller.selectStyle(.crisp))
        XCTAssertFalse(controller.setRespectReduceMotion(true))
        XCTAssertFalse(controller.setEmphasizeHighValueMerges(true))

        XCTAssertTrue(controller.selectStyle(.gentle))
        XCTAssertTrue(controller.setEmphasizeHighValueMerges(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Gentle (motion-safe)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setRespectReduceMotion(false))
        XCTAssertFalse(controller.setEmphasizeHighValueMerges(true))
        XCTAssertTrue(controller.snapshot.respectReduceMotion)
        XCTAssertFalse(controller.snapshot.emphasizeHighValueMerges)

        XCTAssertTrue(controller.selectStyle(.bold))
        XCTAssertTrue(controller.setRespectReduceMotion(false))
        XCTAssertFalse(controller.snapshot.respectReduceMotion)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileMergePulsePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_merge_pulse_preset.v1"

        let store = UserDefaultsTileMergePulsePresetStore(userDefaults: defaults, key: key)
        let controller = TileMergePulsePresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.bold))
        XCTAssertTrue(controller.setRespectReduceMotion(false))

        let reloaded = TileMergePulsePresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .bold)
        XCTAssertFalse(reloaded.snapshot.respectReduceMotion)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = TileMergePulsePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setRespectReduceMotion(true))
        XCTAssertFalse(corrupted.setEmphasizeHighValueMerges(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileMergePulsePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTileMergePulsePresetStore: TileMergePulsePresetStore {
            private(set) var clearCount = 0
            private let snapshot = TileMergePulsePresetSnapshot()

            func load() throws -> TileMergePulsePresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TileMergePulsePresetSnapshot) throws {
                throw TileMergePulsePresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTileMergePulsePresetStore()
        let controller = TileMergePulsePresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.gentle))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TileMergePulsePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = TileMergePulsePresetCardView(
            snapshot: TileMergePulsePresetSnapshot(style: .off, respectReduceMotion: true, emphasizeHighValueMerges: true)
        )
        XCTAssertEqual(offCard.visualState, .staticTile)
        XCTAssertEqual(offCard.motionSafeButtonLabel, "Motion-Safe: Disabled")
        XCTAssertEqual(offCard.highValueBoostButtonLabel, "High-Tile Boost: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile merge pulse: Off")
        _ = offCard.body

        let gentleCard = TileMergePulsePresetCardView(
            snapshot: TileMergePulsePresetSnapshot(style: .gentle, respectReduceMotion: true, emphasizeHighValueMerges: false)
        )
        XCTAssertEqual(gentleCard.visualState, .subtle)
        XCTAssertEqual(gentleCard.motionSafeButtonLabel, "Motion-Safe: On")
        XCTAssertEqual(gentleCard.highValueBoostButtonLabel, "High-Tile Boost: Off")
        _ = gentleCard.body

        var selectedStyle: TileMergePulseOption?
        var toggledMotion = false
        var toggledBoost = false
        let boldCard = TileMergePulsePresetCardView(
            snapshot: TileMergePulsePresetSnapshot(style: .bold, respectReduceMotion: true, emphasizeHighValueMerges: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleRespectReduceMotion: { toggledMotion = true },
            onToggleEmphasizeHighValueMerges: { toggledBoost = true }
        )
        XCTAssertEqual(boldCard.visualState, .energetic)
        XCTAssertEqual(boldCard.motionSafeButtonLabel, "Motion-Safe: On")
        XCTAssertEqual(boldCard.highValueBoostButtonLabel, "High-Tile Boost: On")
        XCTAssertTrue(boldCard.accessibilitySummary.contains("Reduce Motion respected"))
        XCTAssertTrue(boldCard.accessibilitySummary.contains("High-value merges emphasized"))
        boldCard.onSelectStyle?(.crisp)
        boldCard.onToggleRespectReduceMotion?()
        boldCard.onToggleEmphasizeHighValueMerges?()
        XCTAssertEqual(selectedStyle, .crisp)
        XCTAssertTrue(toggledMotion)
        XCTAssertTrue(toggledBoost)
        _ = boldCard.body

        var didReset = false
        let errorBanner = TileMergePulsePresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
