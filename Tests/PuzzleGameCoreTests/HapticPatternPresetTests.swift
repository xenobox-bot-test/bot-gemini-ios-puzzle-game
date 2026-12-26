import Foundation
import XCTest
@testable import PuzzleGameCore

final class HapticPatternPresetTests: XCTestCase {
    func testProfilesSnapshotAndStatusLabels() {
        XCTAssertEqual(HapticPatternProfile.off.intensityScale, 0.0)
        XCTAssertLessThan(HapticPatternProfile.off.intensityScale, HapticPatternProfile.soft.intensityScale)
        XCTAssertLessThan(HapticPatternProfile.soft.intensityScale, HapticPatternProfile.crisp.intensityScale)
        XCTAssertLessThan(HapticPatternProfile.crisp.intensityScale, HapticPatternProfile.punchy.intensityScale)

        let defaultSnapshot = HapticPatternPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isActive)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Crisp (merge)")

        let noneSelected = HapticPatternPresetSnapshot(profile: .soft, vibrateOnMerge: false, vibrateOnBoundaryBump: false)
        XCTAssertFalse(noneSelected.isActive)
        XCTAssertEqual(noneSelected.statusLabel, "Soft (none)")

        let offSnapshot = HapticPatternPresetSnapshot(profile: .off)
        XCTAssertFalse(offSnapshot.isActive)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")
    }

    func testControllerTransitionsAndBoundaries() {
        let controller = HapticPatternPresetController()
        XCTAssertFalse(controller.selectProfile(.crisp))
        XCTAssertFalse(controller.setVibrateOnMerge(true))
        XCTAssertFalse(controller.setVibrateOnBoundaryBump(false))

        XCTAssertTrue(controller.selectProfile(.punchy))
        XCTAssertTrue(controller.setVibrateOnBoundaryBump(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Punchy (merge, bump)")

        XCTAssertTrue(controller.setVibrateOnMerge(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Punchy (bump)")

        XCTAssertTrue(controller.selectProfile(.off))
        XCTAssertFalse(controller.setVibrateOnMerge(true))
        XCTAssertFalse(controller.setVibrateOnBoundaryBump(false))
        XCTAssertFalse(controller.snapshot.vibrateOnMerge)
        XCTAssertTrue(controller.snapshot.vibrateOnBoundaryBump)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "HapticPatternPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.haptic_pattern_preset.v1"

        let store = UserDefaultsHapticPatternPresetStore(userDefaults: defaults, key: key)
        let controller = HapticPatternPresetController(store: store)
        XCTAssertTrue(controller.selectProfile(.soft))
        XCTAssertTrue(controller.setVibrateOnBoundaryBump(true))

        let reloaded = HapticPatternPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.profile, .soft)
        XCTAssertTrue(reloaded.snapshot.vibrateOnBoundaryBump)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"profile":"ultra","vibrateOnMerge":true,"vibrateOnBoundaryBump":false}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = HapticPatternPresetController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectProfile(.punchy))
            XCTAssertFalse(corrupted.setVibrateOnMerge(false))
            XCTAssertFalse(corrupted.setVibrateOnBoundaryBump(true))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, HapticPatternPresetSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let inactiveCard = HapticPatternPresetCardView(
            snapshot: HapticPatternPresetSnapshot(profile: .off)
        )
        XCTAssertEqual(inactiveCard.visualState, .inactive)
        XCTAssertEqual(inactiveCard.mergeButtonLabel, "Merge: Disabled")
        XCTAssertEqual(inactiveCard.bumpButtonLabel, "Bump: Disabled")
        XCTAssertEqual(inactiveCard.accessibilitySummary, "Haptic pattern: Off")
        _ = inactiveCard.body

        let activeCard = HapticPatternPresetCardView(
            snapshot: HapticPatternPresetSnapshot(profile: .crisp)
        )
        XCTAssertEqual(activeCard.visualState, .active)
        XCTAssertEqual(activeCard.mergeButtonLabel, "Merge: On")
        XCTAssertEqual(activeCard.bumpButtonLabel, "Bump: Off")
        _ = activeCard.body

        var selectedProfile: HapticPatternProfile?
        var toggledMerge = false
        var toggledBump = false
        let strongCard = HapticPatternPresetCardView(
            snapshot: HapticPatternPresetSnapshot(profile: .punchy, vibrateOnMerge: true, vibrateOnBoundaryBump: true),
            onSelectProfile: { selectedProfile = $0 },
            onToggleMergeHaptic: { toggledMerge = true },
            onToggleBoundaryBumpHaptic: { toggledBump = true }
        )
        XCTAssertEqual(strongCard.visualState, .strong)
        XCTAssertEqual(strongCard.mergeButtonLabel, "Merge: On")
        XCTAssertEqual(strongCard.bumpButtonLabel, "Bump: On")
        XCTAssertTrue(strongCard.accessibilitySummary.contains("Merge vibration enabled"))
        XCTAssertTrue(strongCard.accessibilitySummary.contains("Boundary bump vibration enabled"))
        strongCard.onSelectProfile?(.soft)
        strongCard.onToggleMergeHaptic?()
        strongCard.onToggleBoundaryBumpHaptic?()
        XCTAssertEqual(selectedProfile, .soft)
        XCTAssertTrue(toggledMerge)
        XCTAssertTrue(toggledBump)
        _ = strongCard.body

        var didReset = false
        let errorBanner = HapticPatternPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveHapticPatternPresetStore: HapticPatternPresetStore {
            private(set) var clearCount = 0
            private let snapshot = HapticPatternPresetSnapshot()

            func load() throws -> HapticPatternPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: HapticPatternPresetSnapshot) throws {
                throw HapticPatternPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveHapticPatternPresetStore()
        let controller = HapticPatternPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectProfile(.punchy))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, HapticPatternPresetSnapshot())
    }
}
