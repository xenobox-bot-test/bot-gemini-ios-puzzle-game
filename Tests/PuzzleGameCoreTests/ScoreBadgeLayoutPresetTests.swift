import Foundation
import XCTest
@testable import PuzzleGameCore

final class ScoreBadgeLayoutPresetTests: XCTestCase {
    func testSnapshotLayoutDeltaGuardAndStatusLabels() {
        let defaultSnapshot = ScoreBadgeLayoutPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.layout, .standard)
        XCTAssertTrue(defaultSnapshot.showBestDelta)
        XCTAssertFalse(defaultSnapshot.alignNumbersTrailing)
        XCTAssertTrue(defaultSnapshot.showsDeltaInCurrentLayout)
        XCTAssertEqual(defaultSnapshot.layout.columnCount, 2)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Standard (delta)")

        let compact = ScoreBadgeLayoutPresetSnapshot(
            layout: .compact,
            showBestDelta: true,
            alignNumbersTrailing: false
        )
        XCTAssertFalse(compact.showsDeltaInCurrentLayout)
        XCTAssertEqual(compact.statusLabel, "Compact")

        let stacked = ScoreBadgeLayoutPresetSnapshot(
            layout: .stacked,
            showBestDelta: true,
            alignNumbersTrailing: true
        )
        XCTAssertEqual(stacked.layout.columnCount, 1)
        XCTAssertEqual(stacked.statusLabel, "Stacked (delta, trailing)")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = ScoreBadgeLayoutPresetController()
        XCTAssertFalse(controller.selectLayout(.standard))
        XCTAssertFalse(controller.setShowBestDelta(true))
        XCTAssertFalse(controller.setAlignNumbersTrailing(false))

        XCTAssertTrue(controller.selectLayout(.wide))
        XCTAssertTrue(controller.setAlignNumbersTrailing(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Wide (delta, trailing)")

        XCTAssertTrue(controller.selectLayout(.compact))
        XCTAssertFalse(controller.setShowBestDelta(false))
        XCTAssertTrue(controller.snapshot.showBestDelta)
        XCTAssertFalse(controller.snapshot.showsDeltaInCurrentLayout)
        XCTAssertEqual(controller.snapshot.statusLabel, "Compact (trailing)")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "ScoreBadgeLayoutPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.score_badge_layout_preset.v1"

        let store = UserDefaultsScoreBadgeLayoutPresetStore(userDefaults: defaults, key: key)
        let controller = ScoreBadgeLayoutPresetController(store: store)
        XCTAssertTrue(controller.selectLayout(.stacked))
        XCTAssertTrue(controller.setShowBestDelta(false))

        let reloaded = ScoreBadgeLayoutPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.layout, .stacked)
        XCTAssertFalse(reloaded.snapshot.showBestDelta)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = ScoreBadgeLayoutPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectLayout(.compact))
        XCTAssertFalse(corrupted.setShowBestDelta(true))
        XCTAssertFalse(corrupted.setAlignNumbersTrailing(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, ScoreBadgeLayoutPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveScoreBadgeLayoutPresetStore: ScoreBadgeLayoutPresetStore {
            private(set) var clearCount = 0
            private let snapshot = ScoreBadgeLayoutPresetSnapshot()

            func load() throws -> ScoreBadgeLayoutPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: ScoreBadgeLayoutPresetSnapshot) throws {
                throw ScoreBadgeLayoutPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveScoreBadgeLayoutPresetStore()
        let controller = ScoreBadgeLayoutPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectLayout(.wide))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, ScoreBadgeLayoutPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let compactCard = ScoreBadgeLayoutPresetCardView(
            snapshot: ScoreBadgeLayoutPresetSnapshot(layout: .compact, showBestDelta: true, alignNumbersTrailing: false)
        )
        XCTAssertEqual(compactCard.visualState, .condensed)
        XCTAssertEqual(compactCard.bestDeltaButtonLabel, "Best Delta: Hidden")
        XCTAssertEqual(compactCard.accessibilitySummary, "Score badge layout: Compact")
        _ = compactCard.body

        let standardOffCard = ScoreBadgeLayoutPresetCardView(
            snapshot: ScoreBadgeLayoutPresetSnapshot(layout: .standard, showBestDelta: false, alignNumbersTrailing: false)
        )
        XCTAssertEqual(standardOffCard.visualState, .balanced)
        XCTAssertEqual(standardOffCard.bestDeltaButtonLabel, "Best Delta: Off")
        _ = standardOffCard.body

        var selectedLayout: ScoreBadgeLayoutOption?
        var toggledDelta = false
        var toggledTrailing = false
        let wideCard = ScoreBadgeLayoutPresetCardView(
            snapshot: ScoreBadgeLayoutPresetSnapshot(layout: .wide, showBestDelta: true, alignNumbersTrailing: true),
            onSelectLayout: { selectedLayout = $0 },
            onToggleShowBestDelta: { toggledDelta = true },
            onToggleAlignNumbersTrailing: { toggledTrailing = true }
        )
        XCTAssertEqual(wideCard.visualState, .spacious)
        XCTAssertEqual(wideCard.bestDeltaButtonLabel, "Best Delta: On")
        XCTAssertTrue(wideCard.accessibilitySummary.contains("Best score delta shown"))
        XCTAssertTrue(wideCard.accessibilitySummary.contains("Trailing number alignment enabled"))
        wideCard.onSelectLayout?(.stacked)
        wideCard.onToggleShowBestDelta?()
        wideCard.onToggleAlignNumbersTrailing?()
        XCTAssertEqual(selectedLayout, .stacked)
        XCTAssertTrue(toggledDelta)
        XCTAssertTrue(toggledTrailing)
        _ = wideCard.body

        var didReset = false
        let errorBanner = ScoreBadgeLayoutPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
