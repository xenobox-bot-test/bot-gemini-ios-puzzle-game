import XCTest
@testable import PuzzleGameCore

final class PlayerAchievementSummaryVisualTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testEmptyPartialAndCompleteAchievementStates() {
        let emptyView = PlayerAchievementSummaryView(snapshot: PlayerAchievementSnapshot())
        XCTAssertFalse(emptyView.isAllUnlocked)
        XCTAssertEqual(emptyView.clampedProgressRatio, 0)
        XCTAssertEqual(emptyView.completionPercentage, 0)
        XCTAssertEqual(emptyView.completionBadgeText, "0%")
        if let firstID = PlayerAchievementID.allCases.first {
            XCTAssertEqual(emptyView.statusSystemImage(for: firstID), "lock")
        }

        let firstID = PlayerAchievementID.allCases[0]
        let partialSnapshot = PlayerAchievementSnapshot(unlockedRecords: [
            firstID: PlayerAchievementRecord(id: firstID, unlockedAt: Date(timeIntervalSince1970: 1000))
        ])
        let partialView = PlayerAchievementSummaryView(snapshot: partialSnapshot)
        XCTAssertFalse(partialView.isAllUnlocked)
        XCTAssertGreaterThan(partialView.clampedProgressRatio, 0)
        XCTAssertLessThan(partialView.clampedProgressRatio, 1)
        XCTAssertEqual(partialView.completionBadgeText, "\(partialView.completionPercentage)%")
        XCTAssertEqual(partialView.statusSystemImage(for: firstID), "checkmark.seal.fill")

        var allRecords: [PlayerAchievementID: PlayerAchievementRecord] = [:]
        for id in PlayerAchievementID.allCases {
            allRecords[id] = PlayerAchievementRecord(id: id, unlockedAt: Date(timeIntervalSince1970: 2000))
        }
        let completeView = PlayerAchievementSummaryView(snapshot: PlayerAchievementSnapshot(unlockedRecords: allRecords))
        XCTAssertTrue(completeView.isAllUnlocked)
        XCTAssertEqual(completeView.clampedProgressRatio, 1.0)
        XCTAssertEqual(completeView.completionPercentage, 100)
        XCTAssertEqual(completeView.completionBadgeText, "Complete")
    }
    #endif
}
