import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class ShieldAndGalleryAccessibilityTests: XCTestCase {
    func testDailyStreakShieldCardVisualAndVoiceOverStates() {
        let normal = DailyStreakShieldCardView(
            snapshot: DailyStreakShieldSnapshot(availableShields: 2, maxShields: 3, totalShieldsUsed: 1)
        )
        XCTAssertEqual(normal.visualState, .normal)
        XCTAssertNil(normal.errorDetailText)
        XCTAssertEqual(normal.accessibilitySummary, "Streak Shields: 2/3, used total 1")
        XCTAssertEqual(normal.accessibilityHint, "Activate Protect to preserve today's streak")

        let depleted = DailyStreakShieldCardView(
            snapshot: DailyStreakShieldSnapshot(availableShields: 0, maxShields: 3, totalShieldsUsed: 3)
        )
        XCTAssertEqual(depleted.visualState, .warning)
        XCTAssertEqual(depleted.accessibilitySummary, "Streak Shields: 0/3, none remaining, used total 3")
        XCTAssertEqual(depleted.accessibilityHint, "Earn a new shield to protect future streaks")

        let corrupted = DailyStreakShieldCardView(
            snapshot: DailyStreakShieldSnapshot(availableShields: 1, maxShields: 3),
            error: .corruptedData
        )
        XCTAssertEqual(corrupted.visualState, .error)
        XCTAssertEqual(corrupted.errorDetailText, "Shield data could not be loaded.")
        XCTAssertEqual(corrupted.accessibilityHint, "Reset to recover streak shield data")

        let saveFailed = DailyStreakShieldCardView(
            snapshot: DailyStreakShieldSnapshot(availableShields: 1, maxShields: 3),
            error: .saveFailed
        )
        XCTAssertEqual(saveFailed.visualState, .error)
        XCTAssertEqual(saveFailed.errorDetailText, "Shield changes could not be saved.")
        XCTAssertEqual(saveFailed.accessibilityHint, "Reset to recover streak shield data")
    }

    func testBoardSnapshotGalleryCardVisualAndVoiceOverStates() {
        let empty = BoardSnapshotGalleryCardView(
            snapshot: BoardSnapshotGallerySnapshot(records: [], maxCapacity: 2)
        )
        XCTAssertEqual(empty.visualState, .normal)
        XCTAssertFalse(empty.isAtCapacity)
        XCTAssertEqual(empty.statusAccessibilityLabel, "Snapshot gallery empty")
        XCTAssertEqual(empty.accessibilityHint, "Complete a game to record a snapshot")

        let record1 = BoardSnapshotRecord(dateKey: "2026-12-25", boardSize: 4, score: 500, highestTile: 256, moveCount: 30)
        let record2 = BoardSnapshotRecord(dateKey: "2026-12-26", boardSize: 4, score: 1200, highestTile: 512, moveCount: 55)

        let partial = BoardSnapshotGalleryCardView(
            snapshot: BoardSnapshotGallerySnapshot(records: [record1], maxCapacity: 2)
        )
        XCTAssertEqual(partial.visualState, .normal)
        XCTAssertFalse(partial.isAtCapacity)
        XCTAssertEqual(partial.statusAccessibilityLabel, "Snapshot gallery, 1 of 2 saved, best score 500")
        XCTAssertEqual(partial.accessibilityHint, "Shows your most recent saved board snapshots")

        let full = BoardSnapshotGalleryCardView(
            snapshot: BoardSnapshotGallerySnapshot(records: [record1, record2], maxCapacity: 2)
        )
        XCTAssertEqual(full.visualState, .warning)
        XCTAssertTrue(full.isAtCapacity)
        XCTAssertEqual(full.statusAccessibilityLabel, "Snapshot gallery, 2 of 2 saved, best score 1200, storage limit reached")
        XCTAssertEqual(full.accessibilityHint, "Oldest snapshots will be replaced or Clear to free space")

        let errorCard = BoardSnapshotGalleryCardView(
            snapshot: BoardSnapshotGallerySnapshot(records: [record1, record2], maxCapacity: 2),
            error: .corruptedData
        )
        XCTAssertEqual(errorCard.visualState, .error)
        XCTAssertEqual(errorCard.statusAccessibilityLabel, "Snapshot gallery error: corrupted data")
        XCTAssertEqual(errorCard.accessibilityHint, "Clear to recover saved snapshot gallery")
    }
}
#endif
