import Foundation
import XCTest
@testable import PuzzleGameCore

final class GameOverSummaryStylePresetTests: XCTestCase {
    func testSnapshotMetricsAndStatusLabels() {
        let defaultSnapshot = GameOverSummaryStylePresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .card)
        XCTAssertTrue(defaultSnapshot.boostHighContrast)
        XCTAssertFalse(defaultSnapshot.includeShareBadge)
        XCTAssertEqual(defaultSnapshot.effectiveMetricCount(), 4)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Card (high-contrast)")

        let minimalWithBadge = GameOverSummaryStylePresetSnapshot(style: .minimal, boostHighContrast: false, includeShareBadge: true)
        XCTAssertFalse(minimalWithBadge.showsShareBadge)
        XCTAssertEqual(minimalWithBadge.effectiveMetricCount(), 2)
        XCTAssertEqual(minimalWithBadge.statusLabel, "Minimal")

        let detailed = GameOverSummaryStylePresetSnapshot(style: .detailed, boostHighContrast: true, includeShareBadge: true)
        XCTAssertTrue(detailed.showsShareBadge)
        XCTAssertEqual(detailed.effectiveMetricCount(isHighContrast: false), 6)
        XCTAssertEqual(detailed.effectiveMetricCount(isHighContrast: true), 4)
        XCTAssertEqual(detailed.statusLabel, "Detailed (high-contrast, share-badge)")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = GameOverSummaryStylePresetController()
        XCTAssertFalse(controller.selectStyle(.card))
        XCTAssertFalse(controller.setBoostHighContrast(true))
        XCTAssertFalse(controller.setIncludeShareBadge(false))

        XCTAssertTrue(controller.selectStyle(.shareReady))
        XCTAssertTrue(controller.setIncludeShareBadge(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Share Ready (high-contrast, share-badge)")

        XCTAssertTrue(controller.selectStyle(.minimal))
        XCTAssertFalse(controller.setIncludeShareBadge(false))
        XCTAssertTrue(controller.snapshot.includeShareBadge)
        XCTAssertFalse(controller.snapshot.showsShareBadge)
        XCTAssertEqual(controller.snapshot.statusLabel, "Minimal (high-contrast)")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "GameOverSummaryStylePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.game_over_summary_style_preset.v1"

        let store = UserDefaultsGameOverSummaryStylePresetStore(userDefaults: defaults, key: key)
        let controller = GameOverSummaryStylePresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.detailed))
        XCTAssertTrue(controller.setBoostHighContrast(false))

        let reloaded = GameOverSummaryStylePresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .detailed)
        XCTAssertFalse(reloaded.snapshot.boostHighContrast)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = GameOverSummaryStylePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.minimal))
        XCTAssertFalse(corrupted.setBoostHighContrast(true))
        XCTAssertFalse(corrupted.setIncludeShareBadge(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, GameOverSummaryStylePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveGameOverSummaryStylePresetStore: GameOverSummaryStylePresetStore {
            private(set) var clearCount = 0
            private let snapshot = GameOverSummaryStylePresetSnapshot()

            func load() throws -> GameOverSummaryStylePresetSnapshot {
                snapshot
            }

            func save(_ snapshot: GameOverSummaryStylePresetSnapshot) throws {
                throw GameOverSummaryStylePresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveGameOverSummaryStylePresetStore()
        let controller = GameOverSummaryStylePresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.shareReady))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, GameOverSummaryStylePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let minimalCard = GameOverSummaryStylePresetCardView(
            snapshot: GameOverSummaryStylePresetSnapshot(style: .minimal, boostHighContrast: false, includeShareBadge: true)
        )
        XCTAssertEqual(minimalCard.visualState, .compact)
        XCTAssertEqual(minimalCard.shareBadgeButtonLabel, "Share Badge: Hidden")
        XCTAssertEqual(minimalCard.accessibilitySummary, "Game over summary style: Minimal")
        _ = minimalCard.body

        let cardView = GameOverSummaryStylePresetCardView(
            snapshot: GameOverSummaryStylePresetSnapshot(style: .card)
        )
        XCTAssertEqual(cardView.visualState, .balanced)
        XCTAssertEqual(cardView.shareBadgeButtonLabel, "Share Badge: Off")
        _ = cardView.body

        var selectedStyle: GameOverSummaryStyleOption?
        var toggledContrast = false
        var toggledBadge = false
        let shareCard = GameOverSummaryStylePresetCardView(
            snapshot: GameOverSummaryStylePresetSnapshot(style: .shareReady, boostHighContrast: true, includeShareBadge: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleBoostHighContrast: { toggledContrast = true },
            onToggleIncludeShareBadge: { toggledBadge = true }
        )
        XCTAssertEqual(shareCard.visualState, .expressive)
        XCTAssertEqual(shareCard.shareBadgeButtonLabel, "Share Badge: On")
        XCTAssertTrue(shareCard.accessibilitySummary.contains("High contrast enabled"))
        XCTAssertTrue(shareCard.accessibilitySummary.contains("Share badge included"))
        shareCard.onSelectStyle?(.detailed)
        shareCard.onToggleBoostHighContrast?()
        shareCard.onToggleIncludeShareBadge?()
        XCTAssertEqual(selectedStyle, .detailed)
        XCTAssertTrue(toggledContrast)
        XCTAssertTrue(toggledBadge)
        _ = shareCard.body

        var didReset = false
        let errorBanner = GameOverSummaryStylePresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
