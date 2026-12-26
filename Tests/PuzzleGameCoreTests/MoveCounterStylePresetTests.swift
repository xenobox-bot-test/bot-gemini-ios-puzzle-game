import Foundation
import XCTest
@testable import PuzzleGameCore

final class MoveCounterStylePresetTests: XCTestCase {
    func testSnapshotFormattingGuardsAndStatusLabels() {
        let defaultSnapshot = MoveCounterStylePresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .numeric)
        XCTAssertFalse(defaultSnapshot.showMovesPerMinute)
        XCTAssertTrue(defaultSnapshot.highlightLowMoves)
        XCTAssertEqual(defaultSnapshot.formattedCounter(moveCount: -5), "0")
        XCTAssertEqual(defaultSnapshot.formattedCounter(moveCount: 42), "42")
        XCTAssertEqual(defaultSnapshot.statusLabel, "Numeric (low-alert)")

        let hidden = MoveCounterStylePresetSnapshot(
            style: .hidden,
            showMovesPerMinute: true,
            highlightLowMoves: true
        )
        XCTAssertFalse(hidden.isVisible)
        XCTAssertEqual(hidden.formattedCounter(moveCount: 12), "")
        XCTAssertEqual(hidden.statusLabel, "Hidden")

        let pill = MoveCounterStylePresetSnapshot(
            style: .pill,
            showMovesPerMinute: true,
            highlightLowMoves: false
        )
        XCTAssertTrue(pill.style.showsLabelPrefix)
        XCTAssertEqual(pill.formattedCounter(moveCount: 7), "Moves: 7")
        XCTAssertEqual(pill.statusLabel, "Pill (pace)")

        let progress = MoveCounterStylePresetSnapshot(
            style: .progress,
            showMovesPerMinute: false,
            highlightLowMoves: false
        )
        XCTAssertEqual(progress.formattedCounter(moveCount: 0), "0 moves")
        XCTAssertEqual(progress.formattedCounter(moveCount: 1), "1 move")
        XCTAssertEqual(progress.formattedCounter(moveCount: 19), "19 moves")
        XCTAssertEqual(progress.statusLabel, "Progress")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = MoveCounterStylePresetController()
        XCTAssertFalse(controller.selectStyle(.numeric))
        XCTAssertFalse(controller.setShowMovesPerMinute(false))
        XCTAssertFalse(controller.setHighlightLowMoves(true))

        XCTAssertTrue(controller.selectStyle(.pill))
        XCTAssertTrue(controller.setShowMovesPerMinute(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Pill (pace, low-alert)")

        XCTAssertTrue(controller.selectStyle(.hidden))
        XCTAssertFalse(controller.setShowMovesPerMinute(false))
        XCTAssertFalse(controller.setHighlightLowMoves(false))
        XCTAssertTrue(controller.snapshot.showMovesPerMinute)
        XCTAssertTrue(controller.snapshot.highlightLowMoves)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "MoveCounterStylePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.move_counter_style_preset.v1"

        let store = UserDefaultsMoveCounterStylePresetStore(userDefaults: defaults, key: key)
        let controller = MoveCounterStylePresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.progress))
        XCTAssertTrue(controller.setHighlightLowMoves(false))

        let reloaded = MoveCounterStylePresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .progress)
        XCTAssertFalse(reloaded.snapshot.highlightLowMoves)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = MoveCounterStylePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.hidden))
        XCTAssertFalse(corrupted.setShowMovesPerMinute(true))
        XCTAssertFalse(corrupted.setHighlightLowMoves(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, MoveCounterStylePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveMoveCounterStylePresetStore: MoveCounterStylePresetStore {
            private(set) var clearCount = 0
            private let snapshot = MoveCounterStylePresetSnapshot()

            func load() throws -> MoveCounterStylePresetSnapshot {
                snapshot
            }

            func save(_ snapshot: MoveCounterStylePresetSnapshot) throws {
                throw MoveCounterStylePresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveMoveCounterStylePresetStore()
        let controller = MoveCounterStylePresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.progress))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, MoveCounterStylePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let hiddenCard = MoveCounterStylePresetCardView(
            snapshot: MoveCounterStylePresetSnapshot(style: .hidden, showMovesPerMinute: true, highlightLowMoves: true)
        )
        XCTAssertEqual(hiddenCard.visualState, .hidden)
        XCTAssertEqual(hiddenCard.paceButtonLabel, "Pace: Disabled")
        XCTAssertEqual(hiddenCard.lowAlertButtonLabel, "Low Alert: Disabled")
        XCTAssertEqual(hiddenCard.accessibilitySummary, "Move counter style: Hidden")
        _ = hiddenCard.body

        let numericCard = MoveCounterStylePresetCardView(
            snapshot: MoveCounterStylePresetSnapshot(style: .numeric)
        )
        XCTAssertEqual(numericCard.visualState, .minimal)
        XCTAssertEqual(numericCard.paceButtonLabel, "Pace: Off")
        XCTAssertEqual(numericCard.lowAlertButtonLabel, "Low Alert: On")
        _ = numericCard.body

        var selectedStyle: MoveCounterStyleOption?
        var toggledPace = false
        var toggledLow = false
        let pillCard = MoveCounterStylePresetCardView(
            snapshot: MoveCounterStylePresetSnapshot(style: .pill, showMovesPerMinute: true, highlightLowMoves: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleShowMovesPerMinute: { toggledPace = true },
            onToggleHighlightLowMoves: { toggledLow = true }
        )
        XCTAssertEqual(pillCard.visualState, .rich)
        XCTAssertEqual(pillCard.paceButtonLabel, "Pace: On")
        XCTAssertEqual(pillCard.lowAlertButtonLabel, "Low Alert: On")
        XCTAssertTrue(pillCard.accessibilitySummary.contains("Moves per minute shown"))
        XCTAssertTrue(pillCard.accessibilitySummary.contains("Low move alert enabled"))
        pillCard.onSelectStyle?(.progress)
        pillCard.onToggleShowMovesPerMinute?()
        pillCard.onToggleHighlightLowMoves?()
        XCTAssertEqual(selectedStyle, .progress)
        XCTAssertTrue(toggledPace)
        XCTAssertTrue(toggledLow)
        _ = pillCard.body

        var didReset = false
        let errorBanner = MoveCounterStylePresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
