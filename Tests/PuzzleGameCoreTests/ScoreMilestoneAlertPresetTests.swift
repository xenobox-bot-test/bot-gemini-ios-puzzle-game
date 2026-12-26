import Foundation
import XCTest
@testable import PuzzleGameCore

final class ScoreMilestoneAlertPresetTests: XCTestCase {
    func testSnapshotDurationsGuardsAndStatusLabels() {
        let defaultSnapshot = ScoreMilestoneAlertPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .banner)
        XCTAssertTrue(defaultSnapshot.respectDoNotDisturb)
        XCTAssertTrue(defaultSnapshot.boostHighContrast)
        XCTAssertEqual(defaultSnapshot.effectiveDisplayDurationSeconds(), 2.4, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectiveDisplayDurationSeconds(isDoNotDisturb: true), 0.0)
        XCTAssertEqual(defaultSnapshot.effectiveDisplayDurationSeconds(isHighContrast: true), 3.0, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Banner (dnd-safe, high-contrast)")

        let off = ScoreMilestoneAlertPresetSnapshot(style: .off, respectDoNotDisturb: true, boostHighContrast: true)
        XCTAssertFalse(off.isEnabled)
        XCTAssertEqual(off.effectiveDisplayDurationSeconds(), 0.0)
        XCTAssertEqual(off.statusLabel, "Off")

        let rawCelebration = ScoreMilestoneAlertPresetSnapshot(style: .celebration, respectDoNotDisturb: false, boostHighContrast: false)
        XCTAssertEqual(rawCelebration.effectiveDisplayDurationSeconds(isDoNotDisturb: true, isHighContrast: true), 3.6, accuracy: 0.001)
        XCTAssertEqual(rawCelebration.statusLabel, "Celebration")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = ScoreMilestoneAlertPresetController()
        XCTAssertFalse(controller.selectStyle(.banner))
        XCTAssertFalse(controller.setRespectDoNotDisturb(true))
        XCTAssertFalse(controller.setBoostHighContrast(true))

        XCTAssertTrue(controller.selectStyle(.subtle))
        XCTAssertTrue(controller.setBoostHighContrast(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Subtle (dnd-safe)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setRespectDoNotDisturb(false))
        XCTAssertFalse(controller.setBoostHighContrast(true))
        XCTAssertTrue(controller.snapshot.respectDoNotDisturb)
        XCTAssertFalse(controller.snapshot.boostHighContrast)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "ScoreMilestoneAlertPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.score_milestone_alert_preset.v1"

        let store = UserDefaultsScoreMilestoneAlertPresetStore(userDefaults: defaults, key: key)
        let controller = ScoreMilestoneAlertPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.celebration))
        XCTAssertTrue(controller.setRespectDoNotDisturb(false))

        let reloaded = ScoreMilestoneAlertPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .celebration)
        XCTAssertFalse(reloaded.snapshot.respectDoNotDisturb)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = ScoreMilestoneAlertPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setRespectDoNotDisturb(true))
        XCTAssertFalse(corrupted.setBoostHighContrast(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, ScoreMilestoneAlertPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveScoreMilestoneAlertPresetStore: ScoreMilestoneAlertPresetStore {
            private(set) var clearCount = 0
            private let snapshot = ScoreMilestoneAlertPresetSnapshot()

            func load() throws -> ScoreMilestoneAlertPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: ScoreMilestoneAlertPresetSnapshot) throws {
                throw ScoreMilestoneAlertPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveScoreMilestoneAlertPresetStore()
        let controller = ScoreMilestoneAlertPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.celebration))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, ScoreMilestoneAlertPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = ScoreMilestoneAlertPresetCardView(
            snapshot: ScoreMilestoneAlertPresetSnapshot(style: .off, respectDoNotDisturb: true, boostHighContrast: true)
        )
        XCTAssertEqual(offCard.visualState, .muted)
        XCTAssertEqual(offCard.dndSafeButtonLabel, "DND Safe: Disabled")
        XCTAssertEqual(offCard.highContrastButtonLabel, "High Contrast: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Score milestone alert: Off")
        _ = offCard.body

        let subtleCard = ScoreMilestoneAlertPresetCardView(
            snapshot: ScoreMilestoneAlertPresetSnapshot(style: .subtle)
        )
        XCTAssertEqual(subtleCard.visualState, .compact)
        XCTAssertEqual(subtleCard.dndSafeButtonLabel, "DND Safe: On")
        XCTAssertEqual(subtleCard.highContrastButtonLabel, "High Contrast: On")
        _ = subtleCard.body

        var selectedStyle: ScoreMilestoneAlertOption?
        var toggledDnd = false
        var toggledContrast = false
        let bannerCard = ScoreMilestoneAlertPresetCardView(
            snapshot: ScoreMilestoneAlertPresetSnapshot(style: .banner, respectDoNotDisturb: true, boostHighContrast: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleRespectDoNotDisturb: { toggledDnd = true },
            onToggleBoostHighContrast: { toggledContrast = true }
        )
        XCTAssertEqual(bannerCard.visualState, .prominent)
        XCTAssertEqual(bannerCard.dndSafeButtonLabel, "DND Safe: On")
        XCTAssertEqual(bannerCard.highContrastButtonLabel, "High Contrast: On")
        XCTAssertTrue(bannerCard.accessibilitySummary.contains("Do Not Disturb respected"))
        XCTAssertTrue(bannerCard.accessibilitySummary.contains("High contrast emphasis enabled"))
        bannerCard.onSelectStyle?(.celebration)
        bannerCard.onToggleRespectDoNotDisturb?()
        bannerCard.onToggleBoostHighContrast?()
        XCTAssertEqual(selectedStyle, .celebration)
        XCTAssertTrue(toggledDnd)
        XCTAssertTrue(toggledContrast)
        _ = bannerCard.body

        var didReset = false
        let errorBanner = ScoreMilestoneAlertPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
