import XCTest
@testable import PuzzleGameCore

final class EndlessScoreGoalTests: XCTestCase {
    func testSelectTargetAndRecordEndlessScoreTrackBestAndCompletions() {
        let controller = EndlessScoreGoalController(store: InMemoryEndlessScoreGoalStore())
        XCTAssertEqual(controller.snapshot.target, .twentyFiveThousand)
        XCTAssertEqual(controller.snapshot.bestEndlessScore, 0)
        XCTAssertEqual(controller.snapshot.goalsReachedCount, 0)
        XCTAssertFalse(controller.snapshot.isReached)

        XCTAssertTrue(controller.selectTarget(.tenThousand))
        XCTAssertEqual(controller.snapshot.target, .tenThousand)

        XCTAssertTrue(controller.recordEndlessScore(4_500))
        XCTAssertEqual(controller.snapshot.bestEndlessScore, 4_500)
        XCTAssertEqual(controller.snapshot.progressFraction, 0.45, accuracy: 0.001)
        XCTAssertEqual(controller.snapshot.goalsReachedCount, 0)
        XCTAssertFalse(controller.snapshot.isReached)

        XCTAssertTrue(controller.recordEndlessScore(12_000))
        XCTAssertEqual(controller.snapshot.bestEndlessScore, 12_000)
        XCTAssertEqual(controller.snapshot.progressFraction, 1.0, accuracy: 0.001)
        XCTAssertEqual(controller.snapshot.goalsReachedCount, 1)
        XCTAssertTrue(controller.snapshot.isReached)

        XCTAssertTrue(controller.recordEndlessScore(15_000))
        XCTAssertEqual(controller.snapshot.bestEndlessScore, 15_000)
        XCTAssertEqual(controller.snapshot.goalsReachedCount, 1)

        XCTAssertTrue(controller.selectTarget(.twentyFiveThousand))
        XCTAssertFalse(controller.snapshot.isReached)
        XCTAssertTrue(controller.recordEndlessScore(26_000))
        XCTAssertEqual(controller.snapshot.goalsReachedCount, 2)
        XCTAssertTrue(controller.snapshot.isReached)
        XCTAssertNil(controller.lastError)
    }

    func testRecordNegativeScoreSetsInvalidScoreError() {
        let controller = EndlessScoreGoalController(store: InMemoryEndlessScoreGoalStore())
        XCTAssertFalse(controller.recordEndlessScore(-100))
        XCTAssertEqual(controller.lastError, .invalidScore)
        XCTAssertEqual(controller.snapshot.bestEndlessScore, 0)
        XCTAssertEqual(
            EndlessScoreGoalError.invalidScore.userFacingMessage,
            "Endless score must be non-negative."
        )
    }

    func testUserDefaultsPersistenceAndReset() {
        let suiteName = "EndlessScoreGoalTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.endless_score_goal"
        let store = UserDefaultsEndlessScoreGoalStore(userDefaults: defaults, key: key)
        let first = EndlessScoreGoalController(store: store)
        XCTAssertTrue(first.selectTarget(.fiftyThousand))
        XCTAssertTrue(first.recordEndlessScore(52_000))

        let reloaded = EndlessScoreGoalController(store: store)
        XCTAssertEqual(reloaded.snapshot.target, .fiftyThousand)
        XCTAssertEqual(reloaded.snapshot.bestEndlessScore, 52_000)
        XCTAssertEqual(reloaded.snapshot.goalsReachedCount, 1)
        XCTAssertNil(reloaded.lastError)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, EndlessScoreGoalSnapshot())
        XCTAssertNil(reloaded.lastError)

        let afterReset = EndlessScoreGoalController(store: store)
        XCTAssertEqual(afterReset.snapshot, EndlessScoreGoalSnapshot())
    }

    func testCorruptedUserDefaultsDataReportsCorruptedDataError() {
        let suiteName = "EndlessScoreGoalTests.corrupt.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.endless_score_goal.corrupt"
        defaults.set(Data("not-json".utf8), forKey: key)

        let store = UserDefaultsEndlessScoreGoalStore(userDefaults: defaults, key: key)
        let controller = EndlessScoreGoalController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(controller.snapshot, EndlessScoreGoalSnapshot())
        XCTAssertFalse(controller.selectTarget(.fiftyThousand))
        XCTAssertFalse(controller.recordEndlessScore(10_000))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(defaults.data(forKey: key), Data("not-json".utf8))

        controller.reset()
        XCTAssertNil(controller.lastError)
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveEndlessScoreGoalStore: EndlessScoreGoalStore {
            private(set) var clearCount = 0
            var errorToThrow: Error = EndlessScoreGoalError.saveFailed
            private let snapshot = EndlessScoreGoalSnapshot()

            func load() throws -> EndlessScoreGoalSnapshot {
                snapshot
            }

            func save(_ snapshot: EndlessScoreGoalSnapshot) throws {
                throw errorToThrow
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveEndlessScoreGoalStore()
        let controller = EndlessScoreGoalController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectTarget(.fiftyThousand))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        store.errorToThrow = NSError(domain: "EndlessScoreGoalTests", code: 1)
        XCTAssertFalse(controller.recordEndlessScore(30_000))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, EndlessScoreGoalSnapshot())
    }

    func testNoOpSelectAndRecordSkipSaveAndPreserveLastError() {
        final class CountingStore: EndlessScoreGoalStore {
            var stored = EndlessScoreGoalSnapshot()
            var shouldThrow = false
            var saveCalls = 0

            func load() throws -> EndlessScoreGoalSnapshot {
                stored
            }

            func save(_ snapshot: EndlessScoreGoalSnapshot) throws {
                saveCalls += 1
                if shouldThrow {
                    throw EndlessScoreGoalError.saveFailed
                }
                stored = snapshot
            }

            func clear() {
                stored = EndlessScoreGoalSnapshot()
                shouldThrow = false
            }
        }

        let store = CountingStore()
        let controller = EndlessScoreGoalController(store: store)
        XCTAssertTrue(controller.recordEndlessScore(5_000))
        let baseline = controller.snapshot

        store.shouldThrow = true
        XCTAssertFalse(controller.selectTarget(.fiftyThousand))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, baseline)
        let savesBeforeNoOp = store.saveCalls

        store.shouldThrow = false
        XCTAssertFalse(controller.selectTarget(baseline.target))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, savesBeforeNoOp)

        XCTAssertFalse(controller.recordEndlessScore(4_000))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, savesBeforeNoOp)

        XCTAssertFalse(controller.recordEndlessScore(5_000))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, savesBeforeNoOp)

        XCTAssertTrue(controller.recordEndlessScore(6_000))
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot.bestEndlessScore, 6_000)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStateAndAccessibilitySummary() {
        let chasing = EndlessScoreGoalCardView(
            snapshot: EndlessScoreGoalSnapshot(target: .twentyFiveThousand, bestEndlessScore: 8_000, goalsReachedCount: 0)
        )
        XCTAssertEqual(chasing.visualState, .chasing)
        XCTAssertEqual(chasing.accessibilitySummary, "Endless goal 25K, best score 8000")
        XCTAssertEqual(
            chasing.accessibilityHintText,
            "Continue playing in endless mode to reach your target score."
        )

        let reached = EndlessScoreGoalCardView(
            snapshot: EndlessScoreGoalSnapshot(target: .twentyFiveThousand, bestEndlessScore: 30_000, goalsReachedCount: 2)
        )
        XCTAssertEqual(reached.visualState, .reached)
        XCTAssertEqual(reached.accessibilitySummary, "Endless goal 25K reached, total completions 2")
        XCTAssertEqual(
            reached.accessibilityHintText,
            "Pick a higher endless target to push your best run."
        )
    }
    #endif
}
