import Foundation
import XCTest
@testable import PuzzleGameCore

final class HighScoreBannerStyleTests: XCTestCase {
    func testVariantsSnapshotFallbacksAndStatusLabels() {
        XCTAssertEqual(HighScoreBannerVariant.hidden.bannerHeightPoints, 0.0)
        XCTAssertLessThan(HighScoreBannerVariant.hidden.bannerHeightPoints, HighScoreBannerVariant.minimal.bannerHeightPoints)
        XCTAssertLessThan(HighScoreBannerVariant.minimal.bannerHeightPoints, HighScoreBannerVariant.compact.bannerHeightPoints)
        XCTAssertLessThan(HighScoreBannerVariant.compact.bannerHeightPoints, HighScoreBannerVariant.celebration.bannerHeightPoints)

        let defaultSnapshot = HighScoreBannerStyleSnapshot()
        XCTAssertTrue(defaultSnapshot.isVisible)
        XCTAssertEqual(defaultSnapshot.variant, .compact)
        XCTAssertEqual(defaultSnapshot.autoDismissSeconds, 5)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Compact (delta, 5s)")

        let fallbackSnapshot = HighScoreBannerStyleSnapshot(autoDismissSeconds: 42)
        XCTAssertEqual(fallbackSnapshot.autoDismissSeconds, HighScoreBannerStyleSnapshot.defaultAutoDismissSeconds)

        let hiddenSnapshot = HighScoreBannerStyleSnapshot(variant: .hidden)
        XCTAssertFalse(hiddenSnapshot.isVisible)
        XCTAssertEqual(hiddenSnapshot.statusLabel, "Hidden")

        let manualCelebration = HighScoreBannerStyleSnapshot(variant: .celebration, showDeltaPoints: false, autoDismissSeconds: 0)
        XCTAssertEqual(manualCelebration.statusLabel, "Celebration (manual)")
    }

    func testControllerTransitionsAndBoundaries() {
        let controller = HighScoreBannerStyleController()
        XCTAssertFalse(controller.selectVariant(.compact))
        XCTAssertFalse(controller.setShowDeltaPoints(true))
        XCTAssertFalse(controller.selectAutoDismissSeconds(5))
        XCTAssertFalse(controller.selectAutoDismissSeconds(99))

        XCTAssertTrue(controller.selectVariant(.celebration))
        XCTAssertTrue(controller.selectAutoDismissSeconds(8))
        XCTAssertEqual(controller.snapshot.statusLabel, "Celebration (delta, 8s)")

        XCTAssertTrue(controller.setShowDeltaPoints(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Celebration (8s)")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "HighScoreBannerStyleTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.high_score_banner_style.v1"

        let store = UserDefaultsHighScoreBannerStyleStore(userDefaults: defaults, key: key)
        let controller = HighScoreBannerStyleController(store: store)
        XCTAssertTrue(controller.selectVariant(.minimal))
        XCTAssertTrue(controller.selectAutoDismissSeconds(3))

        let reloaded = HighScoreBannerStyleController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.variant, .minimal)
        XCTAssertEqual(reloaded.snapshot.autoDismissSeconds, 3)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"variant":"fireworks","showDeltaPoints":true,"autoDismissSeconds":5}"#.utf8),
            Data(#"{"variant":"compact","showDeltaPoints":true,"autoDismissSeconds":17}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = HighScoreBannerStyleController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectVariant(.celebration))
            XCTAssertFalse(corrupted.setShowDeltaPoints(false))
            XCTAssertFalse(corrupted.selectAutoDismissSeconds(8))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, HighScoreBannerStyleSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let hiddenCard = HighScoreBannerStyleCardView(
            snapshot: HighScoreBannerStyleSnapshot(variant: .hidden)
        )
        XCTAssertEqual(hiddenCard.visualState, .hidden)
        XCTAssertEqual(hiddenCard.accessibilitySummary, "High score banner style: Hidden")
        _ = hiddenCard.body

        let standardCard = HighScoreBannerStyleCardView(
            snapshot: HighScoreBannerStyleSnapshot(variant: .compact)
        )
        XCTAssertEqual(standardCard.visualState, .standard)
        _ = standardCard.body

        var selectedVariant: HighScoreBannerVariant?
        var toggledDelta = false
        var selectedSeconds: Int?
        let celebratoryCard = HighScoreBannerStyleCardView(
            snapshot: HighScoreBannerStyleSnapshot(variant: .celebration, showDeltaPoints: true, autoDismissSeconds: 8),
            onSelectVariant: { selectedVariant = $0 },
            onToggleDeltaPoints: { toggledDelta = true },
            onSelectAutoDismissSeconds: { selectedSeconds = $0 }
        )
        XCTAssertEqual(celebratoryCard.visualState, .celebratory)
        XCTAssertTrue(celebratoryCard.accessibilitySummary.contains("Delta points shown"))
        celebratoryCard.onSelectVariant?(.minimal)
        celebratoryCard.onToggleDeltaPoints?()
        celebratoryCard.onSelectAutoDismissSeconds?(3)
        XCTAssertEqual(selectedVariant, .minimal)
        XCTAssertTrue(toggledDelta)
        XCTAssertEqual(selectedSeconds, 3)
        _ = celebratoryCard.body

        var didReset = false
        let errorBanner = HighScoreBannerStyleErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveHighScoreBannerStyleStore: HighScoreBannerStyleStore {
            private(set) var clearCount = 0
            private let snapshot = HighScoreBannerStyleSnapshot()

            func load() throws -> HighScoreBannerStyleSnapshot {
                snapshot
            }

            func save(_ snapshot: HighScoreBannerStyleSnapshot) throws {
                throw HighScoreBannerStyleError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveHighScoreBannerStyleStore()
        let controller = HighScoreBannerStyleController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectVariant(.celebration))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, HighScoreBannerStyleSnapshot())
    }
}
