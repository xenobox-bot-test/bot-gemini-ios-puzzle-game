import Foundation
import XCTest
@testable import PuzzleGameCore

final class UndoButtonPlacementPresetTests: XCTestCase {
    func testSnapshotPlacementGuardsAndStatusLabels() {
        let defaultSnapshot = UndoButtonPlacementPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.placement, .headerTrailing)
        XCTAssertTrue(defaultSnapshot.showRemainingCountBadge)
        XCTAssertFalse(defaultSnapshot.confirmInBottomBar)
        XCTAssertTrue(defaultSnapshot.isVisible)
        XCTAssertFalse(defaultSnapshot.requiresConfirmation)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Header Trailing (badge)")

        let hidden = UndoButtonPlacementPresetSnapshot(
            placement: .hidden,
            showRemainingCountBadge: true,
            confirmInBottomBar: true
        )
        XCTAssertFalse(hidden.isVisible)
        XCTAssertFalse(hidden.requiresConfirmation)
        XCTAssertEqual(hidden.statusLabel, "Hidden")

        let headerWithConfirm = UndoButtonPlacementPresetSnapshot(
            placement: .headerTrailing,
            showRemainingCountBadge: false,
            confirmInBottomBar: true
        )
        XCTAssertFalse(headerWithConfirm.requiresConfirmation)
        XCTAssertEqual(headerWithConfirm.statusLabel, "Header Trailing")

        let bottomLeading = UndoButtonPlacementPresetSnapshot(
            placement: .bottomLeading,
            showRemainingCountBadge: true,
            confirmInBottomBar: true
        )
        XCTAssertTrue(bottomLeading.requiresConfirmation)
        XCTAssertEqual(bottomLeading.statusLabel, "Bottom Leading (badge, confirm)")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = UndoButtonPlacementPresetController()
        XCTAssertFalse(controller.selectPlacement(.headerTrailing))
        XCTAssertFalse(controller.setShowRemainingCountBadge(true))
        XCTAssertFalse(controller.setConfirmInBottomBar(false))

        XCTAssertTrue(controller.selectPlacement(.bottomTrailing))
        XCTAssertTrue(controller.setConfirmInBottomBar(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Bottom Trailing (badge, confirm)")

        XCTAssertTrue(controller.selectPlacement(.hidden))
        XCTAssertFalse(controller.setShowRemainingCountBadge(false))
        XCTAssertFalse(controller.setConfirmInBottomBar(false))
        XCTAssertTrue(controller.snapshot.showRemainingCountBadge)
        XCTAssertTrue(controller.snapshot.confirmInBottomBar)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "UndoButtonPlacementPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.undo_button_placement_preset.v1"

        let store = UserDefaultsUndoButtonPlacementPresetStore(userDefaults: defaults, key: key)
        let controller = UndoButtonPlacementPresetController(store: store)
        XCTAssertTrue(controller.selectPlacement(.bottomLeading))
        XCTAssertTrue(controller.setShowRemainingCountBadge(false))

        let reloaded = UndoButtonPlacementPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.placement, .bottomLeading)
        XCTAssertFalse(reloaded.snapshot.showRemainingCountBadge)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = UndoButtonPlacementPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectPlacement(.hidden))
        XCTAssertFalse(corrupted.setShowRemainingCountBadge(true))
        XCTAssertFalse(corrupted.setConfirmInBottomBar(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, UndoButtonPlacementPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveUndoButtonPlacementPresetStore: UndoButtonPlacementPresetStore {
            private(set) var clearCount = 0
            private let snapshot = UndoButtonPlacementPresetSnapshot()

            func load() throws -> UndoButtonPlacementPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: UndoButtonPlacementPresetSnapshot) throws {
                throw UndoButtonPlacementPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveUndoButtonPlacementPresetStore()
        let controller = UndoButtonPlacementPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectPlacement(.bottomTrailing))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, UndoButtonPlacementPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let hiddenCard = UndoButtonPlacementPresetCardView(
            snapshot: UndoButtonPlacementPresetSnapshot(placement: .hidden, showRemainingCountBadge: true, confirmInBottomBar: true)
        )
        XCTAssertEqual(hiddenCard.visualState, .hidden)
        XCTAssertEqual(hiddenCard.countBadgeButtonLabel, "Count Badge: Hidden")
        XCTAssertEqual(hiddenCard.confirmButtonLabel, "Confirm: Hidden")
        XCTAssertEqual(hiddenCard.accessibilitySummary, "Undo button placement: Hidden")
        _ = hiddenCard.body

        let headerCard = UndoButtonPlacementPresetCardView(
            snapshot: UndoButtonPlacementPresetSnapshot(placement: .headerTrailing, showRemainingCountBadge: false, confirmInBottomBar: true)
        )
        XCTAssertEqual(headerCard.visualState, .topBar)
        XCTAssertEqual(headerCard.countBadgeButtonLabel, "Count Badge: Off")
        XCTAssertEqual(headerCard.confirmButtonLabel, "Confirm: Bottom Only")
        _ = headerCard.body

        var selectedPlacement: UndoButtonPlacementOption?
        var toggledBadge = false
        var toggledConfirm = false
        let bottomCard = UndoButtonPlacementPresetCardView(
            snapshot: UndoButtonPlacementPresetSnapshot(placement: .bottomTrailing, showRemainingCountBadge: true, confirmInBottomBar: true),
            onSelectPlacement: { selectedPlacement = $0 },
            onToggleShowRemainingCountBadge: { toggledBadge = true },
            onToggleConfirmInBottomBar: { toggledConfirm = true }
        )
        XCTAssertEqual(bottomCard.visualState, .thumbZone)
        XCTAssertEqual(bottomCard.countBadgeButtonLabel, "Count Badge: On")
        XCTAssertEqual(bottomCard.confirmButtonLabel, "Confirm: On")
        XCTAssertTrue(bottomCard.accessibilitySummary.contains("Remaining count badge enabled"))
        XCTAssertTrue(bottomCard.accessibilitySummary.contains("Bottom bar confirmation enabled"))
        bottomCard.onSelectPlacement?(.bottomLeading)
        bottomCard.onToggleShowRemainingCountBadge?()
        bottomCard.onToggleConfirmInBottomBar?()
        XCTAssertEqual(selectedPlacement, .bottomLeading)
        XCTAssertTrue(toggledBadge)
        XCTAssertTrue(toggledConfirm)
        _ = bottomCard.body

        var didReset = false
        let errorBanner = UndoButtonPlacementPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
