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

    func testCorruptedUserDefaultsDataSetsCorruptedDataErrorAndBlocksMutations() {
        let suiteName = "SessionGoalChecklistTests.corrupt.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.session_goal_checklist.corrupt"
        let corruptedBytes = Data("corrupt".utf8)
        defaults.set(corruptedBytes, forKey: key)

        let store = UserDefaultsSessionGoalChecklistStore(userDefaults: defaults, key: key)
        let controller = SessionGoalChecklistController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(controller.snapshot, SessionGoalChecklistSnapshot())

        XCTAssertFalse(controller.markCompleted(.makeFirstMerge))
        XCTAssertFalse(controller.toggle(.reachTile64))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(controller.snapshot, SessionGoalChecklistSnapshot())
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        controller.reset()
        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.markCompleted(.makeFirstMerge))
        XCTAssertEqual(controller.snapshot.completedCount, 1)
    }

    func testSaveFailurePreservesSnapshotAndNoOpPreservesLastError() {
        final class FailingSessionGoalChecklistStore: SessionGoalChecklistStore {
            var stored = SessionGoalChecklistSnapshot()
            var saveError: Error?

            func load() throws -> SessionGoalChecklistSnapshot {
                stored
            }

            func save(_ snapshot: SessionGoalChecklistSnapshot) throws {
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = SessionGoalChecklistSnapshot()
                saveError = nil
            }
        }

        let store = FailingSessionGoalChecklistStore()
        let controller = SessionGoalChecklistController(store: store)
        XCTAssertTrue(controller.markCompleted(.makeFirstMerge))
        let expectedSnapshot = controller.snapshot

        store.saveError = SessionGoalChecklistError.saveFailed
        XCTAssertFalse(controller.markCompleted(.reachTile64))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, expectedSnapshot)

        XCTAssertFalse(controller.markCompleted(.makeFirstMerge))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, expectedSnapshot)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesBadgeAndAccessibilityStrings() {
        let empty = SessionGoalChecklistCardView(snapshot: SessionGoalChecklistSnapshot())
        XCTAssertEqual(empty.visualState, .empty)
        XCTAssertNil(empty.completionBadgeTitle)
        XCTAssertEqual(empty.accessibilitySummary, "Session goals: 0 of 3 completed")
        XCTAssertEqual(empty.accessibilityHintText, "3 remaining for this session.")
        _ = empty.body

        let inProgress = SessionGoalChecklistCardView(
            snapshot: SessionGoalChecklistSnapshot(completedItems: [.makeFirstMerge])
        )
        XCTAssertEqual(inProgress.visualState, .inProgress)
        XCTAssertNil(inProgress.completionBadgeTitle)
        XCTAssertEqual(inProgress.accessibilitySummary, "Session goals: 1 of 3 completed")
        XCTAssertEqual(inProgress.accessibilityHintText, "2 remaining for this session.")
        _ = inProgress.body

        let complete = SessionGoalChecklistCardView(
            snapshot: SessionGoalChecklistSnapshot(completedItems: SessionGoalItemID.allCases)
        )
        XCTAssertEqual(complete.visualState, .complete)
        XCTAssertEqual(complete.completionBadgeTitle, "All done")
        XCTAssertEqual(complete.accessibilitySummary, "All 3 session goals completed")
        XCTAssertEqual(
            complete.accessibilityHintText,
            "All goals for this session are complete. Start a new game to reset."
        )
        _ = complete.body
    }
    #endif
}
