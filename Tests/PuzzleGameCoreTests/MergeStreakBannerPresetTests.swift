import Foundation
import XCTest
@testable import PuzzleGameCore

final class MergeStreakBannerPresetTests: XCTestCase {
    func testSnapshotStreakThresholdsGuardsAndStatusLabels() {
        let defaultSnapshot = MergeStreakBannerPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .compact)
        XCTAssertTrue(defaultSnapshot.showMultiplierBadge)
        XCTAssertTrue(defaultSnapshot.keepVisibleDuringCombo)
        XCTAssertFalse(defaultSnapshot.shouldDisplay(forStreakCount: -1))
        XCTAssertFalse(defaultSnapshot.shouldDisplay(forStreakCount: 0))
        XCTAssertFalse(defaultSnapshot.shouldDisplay(forStreakCount: 1))
        XCTAssertTrue(defaultSnapshot.shouldDisplay(forStreakCount: 2))
        XCTAssertEqual(defaultSnapshot.statusLabel, "Compact (badge, sticky)")

        let off = MergeStreakBannerPresetSnapshot(style: .off, showMultiplierBadge: true, keepVisibleDuringCombo: true)
        XCTAssertFalse(off.isEnabled)
        XCTAssertFalse(off.shouldDisplay(forStreakCount: 10))
        XCTAssertEqual(off.statusLabel, "Off")

        let plainGlow = MergeStreakBannerPresetSnapshot(style: .glow, showMultiplierBadge: false, keepVisibleDuringCombo: false)
        XCTAssertFalse(plainGlow.shouldDisplay(forStreakCount: 3))
        XCTAssertTrue(plainGlow.shouldDisplay(forStreakCount: 4))
        XCTAssertEqual(plainGlow.statusLabel, "Glow")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = MergeStreakBannerPresetController()
        XCTAssertFalse(controller.selectStyle(.compact))
        XCTAssertFalse(controller.setShowMultiplierBadge(true))
        XCTAssertFalse(controller.setKeepVisibleDuringCombo(true))

        XCTAssertTrue(controller.selectStyle(.expanded))
        XCTAssertTrue(controller.setKeepVisibleDuringCombo(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Expanded (badge)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setShowMultiplierBadge(false))
        XCTAssertFalse(controller.setKeepVisibleDuringCombo(true))
        XCTAssertTrue(controller.snapshot.showMultiplierBadge)
        XCTAssertFalse(controller.snapshot.keepVisibleDuringCombo)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "MergeStreakBannerPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.merge_streak_banner_preset.v1"

        let store = UserDefaultsMergeStreakBannerPresetStore(userDefaults: defaults, key: key)
        let controller = MergeStreakBannerPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.glow))
        XCTAssertTrue(controller.setShowMultiplierBadge(false))

        let reloaded = MergeStreakBannerPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .glow)
        XCTAssertFalse(reloaded.snapshot.showMultiplierBadge)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = MergeStreakBannerPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setShowMultiplierBadge(true))
        XCTAssertFalse(corrupted.setKeepVisibleDuringCombo(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, MergeStreakBannerPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveMergeStreakBannerPresetStore: MergeStreakBannerPresetStore {
            private(set) var clearCount = 0
            private let snapshot = MergeStreakBannerPresetSnapshot()

            func load() throws -> MergeStreakBannerPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: MergeStreakBannerPresetSnapshot) throws {
                throw MergeStreakBannerPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveMergeStreakBannerPresetStore()
        let controller = MergeStreakBannerPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.glow))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, MergeStreakBannerPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = MergeStreakBannerPresetCardView(
            snapshot: MergeStreakBannerPresetSnapshot(style: .off, showMultiplierBadge: true, keepVisibleDuringCombo: true)
        )
        XCTAssertEqual(offCard.visualState, .hidden)
        XCTAssertEqual(offCard.badgeButtonLabel, "Badge: Disabled")
        XCTAssertEqual(offCard.stickyButtonLabel, "Sticky: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Merge streak banner: Off")
        _ = offCard.body

        let compactCard = MergeStreakBannerPresetCardView(
            snapshot: MergeStreakBannerPresetSnapshot(style: .compact)
        )
        XCTAssertEqual(compactCard.visualState, .sleek)
        XCTAssertEqual(compactCard.badgeButtonLabel, "Badge: On")
        XCTAssertEqual(compactCard.stickyButtonLabel, "Sticky: On")
        _ = compactCard.body

        var selectedStyle: MergeStreakBannerOption?
        var toggledBadge = false
        var toggledSticky = false
        let glowCard = MergeStreakBannerPresetCardView(
            snapshot: MergeStreakBannerPresetSnapshot(style: .glow, showMultiplierBadge: true, keepVisibleDuringCombo: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleShowMultiplierBadge: { toggledBadge = true },
            onToggleKeepVisibleDuringCombo: { toggledSticky = true }
        )
        XCTAssertEqual(glowCard.visualState, .dramatic)
        XCTAssertEqual(glowCard.badgeButtonLabel, "Badge: On")
        XCTAssertEqual(glowCard.stickyButtonLabel, "Sticky: On")
        XCTAssertTrue(glowCard.accessibilitySummary.contains("Multiplier badge enabled"))
        XCTAssertTrue(glowCard.accessibilitySummary.contains("Sticky during combo enabled"))
        glowCard.onSelectStyle?(.expanded)
        glowCard.onToggleShowMultiplierBadge?()
        glowCard.onToggleKeepVisibleDuringCombo?()
        XCTAssertEqual(selectedStyle, .expanded)
        XCTAssertTrue(toggledBadge)
        XCTAssertTrue(toggledSticky)
        _ = glowCard.body

        var didReset = false
        let errorBanner = MergeStreakBannerPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
