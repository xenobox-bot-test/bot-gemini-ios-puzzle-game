import XCTest
@testable import PuzzleGameCore

final class BoardSoftBorderPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = BoardSoftBorderPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .hairline)
        XCTAssertEqual(defaultSnapshot.effectiveBorderWidth(), 1.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveBorderWidth(isActivePlay: true), 1.15, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveBorderWidth(isPaused: true), 0.65, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Hairline (active-highlight, pause-dim)")

        let offSnapshot = BoardSoftBorderPresetSnapshot(style: .off, highlightActiveBoard: true, dimWhenPaused: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveBorderWidth(isActivePlay: true, isPaused: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = BoardSoftBorderPresetSnapshot(style: .plush, highlightActiveBoard: false, dimWhenPaused: false)
        XCTAssertEqual(maxPlain.effectiveBorderWidth(isActivePlay: true, isPaused: true), 3.0, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Plush")

        let maxScaled = BoardSoftBorderPresetSnapshot(style: .plush, highlightActiveBoard: true, dimWhenPaused: false)
        let scaledValue = maxScaled.effectiveBorderWidth(isActivePlay: true)
        XCTAssertEqual(scaledValue, 3.45, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 6.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardSoftBorderPresetController()
        XCTAssertFalse(controller.selectStyle(.hairline))
        XCTAssertFalse(controller.setHighlightActiveBoard(true))
        XCTAssertFalse(controller.setDimWhenPaused(true))

        XCTAssertTrue(controller.selectStyle(.soft))
        XCTAssertTrue(controller.setDimWhenPaused(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Soft (active-highlight)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setHighlightActiveBoard(false))
        XCTAssertFalse(controller.setDimWhenPaused(true))
        XCTAssertTrue(controller.snapshot.highlightActiveBoard)
        XCTAssertFalse(controller.snapshot.dimWhenPaused)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardSoftBorderPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_soft_border_preset.v1"
        let store = UserDefaultsBoardSoftBorderPresetStore(userDefaults: defaults, key: key)
        let controller = BoardSoftBorderPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.plush))
        XCTAssertTrue(controller.setHighlightActiveBoard(false))
        let reloaded = BoardSoftBorderPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.board_soft_border_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardSoftBorderPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setHighlightActiveBoard(true))
        XCTAssertFalse(corrupted.setDimWhenPaused(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardSoftBorderPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardSoftBorderPresetStore {
            func load() throws -> BoardSoftBorderPresetSnapshot { BoardSoftBorderPresetSnapshot() }
            func save(_ snapshot: BoardSoftBorderPresetSnapshot) throws { throw BoardSoftBorderPresetError.saveFailed }
            func clear() {}
        }

        let controller = BoardSoftBorderPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.plush))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardSoftBorderPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardSoftBorderPresetCardView(
            snapshot: BoardSoftBorderPresetSnapshot(style: .off, highlightActiveBoard: true, dimWhenPaused: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Active Highlight: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Pause Dim: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board soft border: Off")
        _ = offCard.body

        let lightCard = BoardSoftBorderPresetCardView(
            snapshot: BoardSoftBorderPresetSnapshot(style: .hairline, highlightActiveBoard: true, dimWhenPaused: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Active Highlight: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Pause Dim: Off")
        _ = lightCard.body

        var selected: BoardSoftBorderStyle?
        let pronouncedCard = BoardSoftBorderPresetCardView(
            snapshot: BoardSoftBorderPresetSnapshot(style: .plush, highlightActiveBoard: false, dimWhenPaused: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.soft)
        XCTAssertEqual(selected, .soft)
        _ = pronouncedCard.body

        var didReset = false
        let banner = BoardSoftBorderPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
