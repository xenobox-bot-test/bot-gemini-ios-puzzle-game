import Foundation
import XCTest
@testable import PuzzleGameCore

final class CornerBadgeStyleTests: XCTestCase {
    func testVariantsSnapshotAndStatusLabels() {
        XCTAssertEqual(CornerBadgeVariant.hidden.cornerRadiusPoints, 0.0)
        XCTAssertLessThan(CornerBadgeVariant.ribbon.cornerRadiusPoints, CornerBadgeVariant.minimal.cornerRadiusPoints)
        XCTAssertLessThan(CornerBadgeVariant.minimal.cornerRadiusPoints, CornerBadgeVariant.pill.cornerRadiusPoints)

        let defaultSnapshot = CornerBadgeStyleSnapshot()
        XCTAssertTrue(defaultSnapshot.isVisible)
        XCTAssertEqual(defaultSnapshot.variant, .pill)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Pill (multiplier)")

        let hiddenSnapshot = CornerBadgeStyleSnapshot(variant: .hidden, showMultiplierText: true, pulseOnNewBest: true)
        XCTAssertFalse(hiddenSnapshot.isVisible)
        XCTAssertEqual(hiddenSnapshot.statusLabel, "Hidden")

        let ribbonSnapshot = CornerBadgeStyleSnapshot(variant: .ribbon, showMultiplierText: true, pulseOnNewBest: true)
        XCTAssertEqual(ribbonSnapshot.statusLabel, "Ribbon (multiplier, pulse)")
    }

    func testControllerTransitionsAndBoundaries() {
        let controller = CornerBadgeStyleController()
        XCTAssertFalse(controller.selectVariant(.pill))
        XCTAssertFalse(controller.setShowMultiplierText(true))
        XCTAssertFalse(controller.setPulseOnNewBest(false))

        XCTAssertTrue(controller.selectVariant(.minimal))
        XCTAssertTrue(controller.setPulseOnNewBest(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Minimal (multiplier, pulse)")

        XCTAssertTrue(controller.setShowMultiplierText(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Minimal (pulse)")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "CornerBadgeStyleTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.corner_badge_style.v1"

        let store = UserDefaultsCornerBadgeStyleStore(userDefaults: defaults, key: key)
        let controller = CornerBadgeStyleController(store: store)
        XCTAssertTrue(controller.selectVariant(.ribbon))
        XCTAssertTrue(controller.setPulseOnNewBest(true))

        let reloaded = CornerBadgeStyleController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.variant, .ribbon)
        XCTAssertTrue(reloaded.snapshot.pulseOnNewBest)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"variant":"sparkle","showMultiplierText":true,"pulseOnNewBest":false}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = CornerBadgeStyleController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectVariant(.hidden))
            XCTAssertFalse(corrupted.setShowMultiplierText(false))
            XCTAssertFalse(corrupted.setPulseOnNewBest(true))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, CornerBadgeStyleSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let hiddenCard = CornerBadgeStyleCardView(
            snapshot: CornerBadgeStyleSnapshot(variant: .hidden)
        )
        XCTAssertEqual(hiddenCard.visualState, .hidden)
        XCTAssertEqual(hiddenCard.accessibilitySummary, "Corner badge style: Hidden")
        _ = hiddenCard.body

        let standardCard = CornerBadgeStyleCardView(
            snapshot: CornerBadgeStyleSnapshot(variant: .pill, pulseOnNewBest: false)
        )
        XCTAssertEqual(standardCard.visualState, .standard)
        _ = standardCard.body

        var selectedVariant: CornerBadgeVariant?
        var toggledMultiplier = false
        var toggledPulse = false
        let animatedCard = CornerBadgeStyleCardView(
            snapshot: CornerBadgeStyleSnapshot(variant: .ribbon, showMultiplierText: true, pulseOnNewBest: true),
            onSelectVariant: { selectedVariant = $0 },
            onToggleMultiplierText: { toggledMultiplier = true },
            onTogglePulseOnNewBest: { toggledPulse = true }
        )
        XCTAssertEqual(animatedCard.visualState, .animated)
        XCTAssertTrue(animatedCard.accessibilitySummary.contains("Multiplier text visible"))
        XCTAssertTrue(animatedCard.accessibilitySummary.contains("Pulse on new best enabled"))
        animatedCard.onSelectVariant?(.minimal)
        animatedCard.onToggleMultiplierText?()
        animatedCard.onTogglePulseOnNewBest?()
        XCTAssertEqual(selectedVariant, .minimal)
        XCTAssertTrue(toggledMultiplier)
        XCTAssertTrue(toggledPulse)
        _ = animatedCard.body

        var didReset = false
        let errorBanner = CornerBadgeStyleErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveCornerBadgeStyleStore: CornerBadgeStyleStore {
            private(set) var clearCount = 0
            private let snapshot = CornerBadgeStyleSnapshot()

            func load() throws -> CornerBadgeStyleSnapshot {
                snapshot
            }

            func save(_ snapshot: CornerBadgeStyleSnapshot) throws {
                throw CornerBadgeStyleError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveCornerBadgeStyleStore()
        let controller = CornerBadgeStyleController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectVariant(.ribbon))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, CornerBadgeStyleSnapshot())
    }
}
