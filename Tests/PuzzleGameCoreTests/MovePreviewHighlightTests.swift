import Foundation
import XCTest
@testable import PuzzleGameCore

final class MovePreviewHighlightTests: XCTestCase {
    func testIntensitySnapshotAndStatusLabels() {
        XCTAssertEqual(MovePreviewIntensity.off.highlightOpacity, 0.0)
        XCTAssertLessThan(MovePreviewIntensity.off.highlightOpacity, MovePreviewIntensity.subtle.highlightOpacity)
        XCTAssertLessThan(MovePreviewIntensity.subtle.highlightOpacity, MovePreviewIntensity.bright.highlightOpacity)

        let defaultSnapshot = MovePreviewHighlightSnapshot()
        XCTAssertTrue(defaultSnapshot.isActive)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Subtle (merges)")

        let noneSelected = MovePreviewHighlightSnapshot(
            intensity: .bright,
            highlightMergeTargets: false,
            highlightEmptyDestinations: false
        )
        XCTAssertFalse(noneSelected.isActive)
        XCTAssertEqual(noneSelected.statusLabel, "Bright (none)")

        let offSnapshot = MovePreviewHighlightSnapshot(intensity: .off)
        XCTAssertFalse(offSnapshot.isActive)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")
    }

    func testControllerTransitionsAndBoundaries() {
        let controller = MovePreviewHighlightController()
        XCTAssertFalse(controller.selectIntensity(.subtle))
        XCTAssertFalse(controller.setHighlightMergeTargets(true))
        XCTAssertFalse(controller.setHighlightEmptyDestinations(false))

        XCTAssertTrue(controller.selectIntensity(.bright))
        XCTAssertTrue(controller.setHighlightEmptyDestinations(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Bright (merges, slots)")

        XCTAssertTrue(controller.setHighlightMergeTargets(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Bright (slots)")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "MovePreviewHighlightTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.move_preview_highlight.v1"

        let store = UserDefaultsMovePreviewHighlightStore(userDefaults: defaults, key: key)
        let controller = MovePreviewHighlightController(store: store)
        XCTAssertTrue(controller.selectIntensity(.bright))
        XCTAssertTrue(controller.setHighlightEmptyDestinations(true))

        let reloaded = MovePreviewHighlightController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.intensity, .bright)
        XCTAssertTrue(reloaded.snapshot.highlightEmptyDestinations)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"intensity":"blazing","highlightMergeTargets":true,"highlightEmptyDestinations":false}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = MovePreviewHighlightController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectIntensity(.off))
            XCTAssertFalse(corrupted.setHighlightMergeTargets(false))
            XCTAssertFalse(corrupted.setHighlightEmptyDestinations(true))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, MovePreviewHighlightSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let inactiveCard = MovePreviewHighlightCardView(
            snapshot: MovePreviewHighlightSnapshot(intensity: .off)
        )
        XCTAssertEqual(inactiveCard.visualState, .inactive)
        XCTAssertEqual(inactiveCard.accessibilitySummary, "Move preview highlight: Off")
        _ = inactiveCard.body

        let subtleCard = MovePreviewHighlightCardView(
            snapshot: MovePreviewHighlightSnapshot(intensity: .subtle, highlightMergeTargets: true)
        )
        XCTAssertEqual(subtleCard.visualState, .subtle)
        _ = subtleCard.body

        var selectedIntensity: MovePreviewIntensity?
        var toggledMerges = false
        var toggledSlots = false
        let brightCard = MovePreviewHighlightCardView(
            snapshot: MovePreviewHighlightSnapshot(intensity: .bright, highlightMergeTargets: true, highlightEmptyDestinations: true),
            onSelectIntensity: { selectedIntensity = $0 },
            onToggleMergeTargets: { toggledMerges = true },
            onToggleEmptyDestinations: { toggledSlots = true }
        )
        XCTAssertEqual(brightCard.visualState, .bright)
        XCTAssertTrue(brightCard.accessibilitySummary.contains("Merge targets highlighted"))
        XCTAssertTrue(brightCard.accessibilitySummary.contains("Empty destinations highlighted"))
        brightCard.onSelectIntensity?(.off)
        brightCard.onToggleMergeTargets?()
        brightCard.onToggleEmptyDestinations?()
        XCTAssertEqual(selectedIntensity, .off)
        XCTAssertTrue(toggledMerges)
        XCTAssertTrue(toggledSlots)
        _ = brightCard.body

        var didReset = false
        let errorBanner = MovePreviewHighlightErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveMovePreviewHighlightStore: MovePreviewHighlightStore {
            private(set) var clearCount = 0
            private let snapshot = MovePreviewHighlightSnapshot()

            func load() throws -> MovePreviewHighlightSnapshot {
                snapshot
            }

            func save(_ snapshot: MovePreviewHighlightSnapshot) throws {
                throw MovePreviewHighlightError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveMovePreviewHighlightStore()
        let controller = MovePreviewHighlightController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectIntensity(.bright))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, MovePreviewHighlightSnapshot())
    }
}
