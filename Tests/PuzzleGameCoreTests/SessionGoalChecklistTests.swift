import XCTest
@testable import PuzzleGameCore

final class SessionGoalChecklistTests: XCTestCase {
    func testMarkCompletedAndToggleTrackProgressWithoutDuplicates() {
        let controller = SessionGoalChecklistController(store: InMemorySessionGoalChecklistStore())
        XCTAssertEqual(controller.snapshot.completedCount, 0)
        XCTAssertEqual(controller.snapshot.totalCount, 3)
        XCTAssertEqual(controller.snapshot.progressFraction, 0, accuracy: 0.001)
        XCTAssertFalse(controller.snapshot.isAllComplete)

        XCTAssertTrue(controller.markCompleted(.makeFirstMerge))
        XCTAssertFalse(controller.markCompleted(.makeFirstMerge))
        XCTAssertEqual(controller.snapshot.completedCount, 1)
        XCTAssertTrue(controller.snapshot.isCompleted(.makeFirstMerge))

        XCTAssertTrue(controller.markCompleted(.reachTile64))
        XCTAssertTrue(controller.markCompleted(.completeCleanStreak5))
        XCTAssertTrue(controller.snapshot.isAllComplete)
        XCTAssertEqual(controller.snapshot.progressFraction, 1.0, accuracy: 0.001)

        XCTAssertTrue(controller.toggle(.reachTile64))
        XCTAssertFalse(controller.snapshot.isCompleted(.reachTile64))
        XCTAssertFalse(controller.snapshot.isAllComplete)
        XCTAssertEqual(controller.snapshot.completedCount, 2)
    }

    func testUserDefaultsPersistenceAndReset() {
        let suiteName = "SessionGoalChecklistTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.session_goal_checklist"
        let store = UserDefaultsSessionGoalChecklistStore(userDefaults: defaults, key: key)
        let first = SessionGoalChecklistController(store: store)
        XCTAssertTrue(first.markCompleted(.makeFirstMerge))

        let reloaded = SessionGoalChecklistController(store: store)
        XCTAssertTrue(reloaded.snapshot.isCompleted(.makeFirstMerge))
        XCTAssertEqual(reloaded.snapshot.completedCount, 1)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, SessionGoalChecklistSnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testCorruptedUserDefaultsDataSetsCorruptedDataError() {
        let suiteName = "SessionGoalChecklistTests.corrupt.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.session_goal_checklist.corrupt"
        defaults.set(Data("corrupt".utf8), forKey: key)

        let store = UserDefaultsSessionGoalChecklistStore(userDefaults: defaults, key: key)
        let controller = SessionGoalChecklistController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(controller.snapshot, SessionGoalChecklistSnapshot())

        controller.reset()
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesAndAccessibilitySummary() {
        let empty = SessionGoalChecklistCardView(snapshot: SessionGoalChecklistSnapshot())
        XCTAssertEqual(empty.visualState, .empty)
        XCTAssertEqual(empty.accessibilitySummary, "Session goals: 0 of 3 completed")
        _ = empty.body

        let inProgress = SessionGoalChecklistCardView(
            snapshot: SessionGoalChecklistSnapshot(completedItems: [.makeFirstMerge])
        )
        XCTAssertEqual(inProgress.visualState, .inProgress)
        XCTAssertEqual(inProgress.accessibilitySummary, "Session goals: 1 of 3 completed")
        _ = inProgress.body

        let complete = SessionGoalChecklistCardView(
            snapshot: SessionGoalChecklistSnapshot(completedItems: SessionGoalItemID.allCases)
        )
        XCTAssertEqual(complete.visualState, .complete)
        XCTAssertEqual(complete.accessibilitySummary, "All 3 session goals completed")
        _ = complete.body
    }
    #endif
}
