import XCTest
@testable import PuzzleGameCore

final class MergeComboTrackerTests: XCTestCase {
    func testInitialSnapshotReportsInactiveCombo() {
        let tracker = MergeComboTracker()
        let snapshot = tracker.snapshot()

        XCTAssertEqual(snapshot.currentCombo, 0)
        XCTAssertEqual(snapshot.bestCombo, 0)
        XCTAssertEqual(snapshot.totalMoves, 0)
        XCTAssertEqual(snapshot.totalMerges, 0)
        XCTAssertEqual(snapshot.tier, .none)
        XCTAssertFalse(snapshot.isComboActive)
        XCTAssertEqual(snapshot.badgeText, "No combo")
        XCTAssertFalse(tracker.canUndo)
    }

    func testNoOpMoveDoesNotChangeCountersOrHistory() {
        var tracker = MergeComboTracker()
        let snapshot = tracker.record(outcome: MoveOutcome(moved: false, scoreGained: 0, mergedCount: 0))

        XCTAssertEqual(snapshot.totalMoves, 0)
        XCTAssertEqual(snapshot.currentCombo, 0)
        XCTAssertFalse(tracker.canUndo)
        XCTAssertFalse(tracker.undo())
    }

    func testConsecutiveMergesEscalateComboTiersAndTrackTotals() {
        var tracker = MergeComboTracker()
        let mergeOutcome = MoveOutcome(moved: true, scoreGained: 16, mergedCount: 1)

        XCTAssertEqual(tracker.record(outcome: mergeOutcome).tier, .none)
        XCTAssertEqual(tracker.record(outcome: mergeOutcome).tier, .heating)
        XCTAssertEqual(tracker.record(outcome: mergeOutcome).tier, .heating)
        XCTAssertEqual(tracker.record(outcome: mergeOutcome).tier, .hot)
        XCTAssertEqual(tracker.record(outcome: mergeOutcome).tier, .hot)
        XCTAssertEqual(tracker.record(outcome: mergeOutcome).tier, .blazing)
        XCTAssertEqual(tracker.record(outcome: mergeOutcome).tier, .blazing)
        XCTAssertEqual(tracker.record(outcome: mergeOutcome).tier, .blazing)
        let ninth = tracker.record(outcome: MoveOutcome(moved: true, scoreGained: 64, mergedCount: 2))

        XCTAssertEqual(ninth.currentCombo, 9)
        XCTAssertEqual(ninth.bestCombo, 9)
        XCTAssertEqual(ninth.totalMoves, 9)
        XCTAssertEqual(ninth.totalMerges, 10)
        XCTAssertEqual(ninth.lastScoreGained, 64)
        XCTAssertEqual(ninth.tier, .unstoppable)
        XCTAssertEqual(ninth.badgeText, "9x Unstoppable")
        XCTAssertTrue(ninth.accessibilityDescription.contains("9 consecutive merges"))
    }

    func testNonMergeMoveResetsCurrentComboButPreservesBest() {
        var tracker = MergeComboTracker()
        _ = tracker.record(outcome: MoveOutcome(moved: true, scoreGained: 8, mergedCount: 1))
        _ = tracker.record(outcome: MoveOutcome(moved: true, scoreGained: 16, mergedCount: 1))
        _ = tracker.record(outcome: MoveOutcome(moved: true, scoreGained: 32, mergedCount: 1))

        let afterSlide = tracker.record(outcome: MoveOutcome(moved: true, scoreGained: 0, mergedCount: 0))
        XCTAssertEqual(afterSlide.currentCombo, 0)
        XCTAssertEqual(afterSlide.bestCombo, 3)
        XCTAssertEqual(afterSlide.totalMoves, 4)
        XCTAssertEqual(afterSlide.totalMerges, 3)
        XCTAssertFalse(afterSlide.isComboActive)
        XCTAssertEqual(afterSlide.badgeText, "No combo")
    }

    func testUndoRestoresPreviousComboStateAndResetClearsAll() {
        var tracker = MergeComboTracker()
        _ = tracker.record(outcome: MoveOutcome(moved: true, scoreGained: 8, mergedCount: 1))
        _ = tracker.record(outcome: MoveOutcome(moved: true, scoreGained: 16, mergedCount: 2))
        _ = tracker.record(outcome: MoveOutcome(moved: true, scoreGained: 0, mergedCount: 0))

        XCTAssertTrue(tracker.undo())
        let restored = tracker.snapshot()
        XCTAssertEqual(restored.currentCombo, 2)
        XCTAssertEqual(restored.bestCombo, 2)
        XCTAssertEqual(restored.totalMoves, 2)
        XCTAssertEqual(restored.totalMerges, 3)
        XCTAssertEqual(restored.lastScoreGained, 16)

        tracker.reset()
        let reset = tracker.snapshot()
        XCTAssertEqual(reset, MergeComboSnapshot())
        XCTAssertFalse(tracker.canUndo)
    }

    func testSnapshotCodableRoundTrip() throws {
        let original = MergeComboSnapshot(
            currentCombo: 4,
            bestCombo: 6,
            totalMoves: 12,
            totalMerges: 8,
            lastScoreGained: 32
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(MergeComboSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)
        XCTAssertEqual(decoded.tier, .hot)
    }

    func testSnapshotDecodingClampsNegativeAndInconsistentValues() throws {
        let json = #"{"currentCombo":-2,"bestCombo":-5,"totalMoves":-1,"totalMerges":-3,"lastScoreGained":-10}"#
        let decoded = try JSONDecoder().decode(MergeComboSnapshot.self, from: Data(json.utf8))
        XCTAssertEqual(decoded.currentCombo, 0)
        XCTAssertEqual(decoded.bestCombo, 0)
        XCTAssertEqual(decoded.totalMoves, 0)
        XCTAssertEqual(decoded.totalMerges, 0)
        XCTAssertEqual(decoded.lastScoreGained, 0)
        XCTAssertEqual(decoded.badgeText, "No combo")

        let inconsistentJson = #"{"currentCombo":5,"bestCombo":2,"totalMoves":5,"totalMerges":5,"lastScoreGained":16}"#
        let inconsistent = try JSONDecoder().decode(MergeComboSnapshot.self, from: Data(inconsistentJson.utf8))
        XCTAssertEqual(inconsistent.currentCombo, 5)
        XCTAssertEqual(inconsistent.bestCombo, 5)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testMergeComboBadgeViewInitializesWithPalette() {
        let snapshot = MergeComboSnapshot(
            currentCombo: 5,
            bestCombo: 7,
            totalMoves: 10,
            totalMerges: 6,
            lastScoreGained: 32
        )
        let view = MergeComboBadgeView(snapshot: snapshot, palette: .forTheme(.dark))
        XCTAssertEqual(view.snapshot, snapshot)
        XCTAssertEqual(view.palette.theme, .dark)
    }
    #endif
}
