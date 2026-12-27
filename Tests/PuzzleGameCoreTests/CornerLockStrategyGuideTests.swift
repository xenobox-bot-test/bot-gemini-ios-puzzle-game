import Foundation
import XCTest
@testable import PuzzleGameCore

final class CornerLockStrategyGuideTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.corner.lock.strategy.guide.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testLessonProgressCornerPreferenceAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.corner_lock_strategy_guide.v1"
        let store = UserDefaultsCornerLockStrategyGuideStore(userDefaults: defaults, key: key)
        let controller = CornerLockStrategyGuideController(store: store)

        XCTAssertEqual(controller.snapshot.preferredCorner, .bottomLeft)
        XCTAssertEqual(controller.snapshot.preferredCorner.primaryDirectionLabel, "Down")
        XCTAssertEqual(controller.snapshot.preferredCorner.secondaryDirectionLabel, "Left")
        XCTAssertEqual(controller.snapshot.preferredCorner.avoidDirectionLabel, "Up")
        XCTAssertEqual(controller.snapshot.nextRecommendedLesson, .keepMaxInCorner)
        XCTAssertEqual(controller.snapshot.summaryLabel, "Bottom Left · 0/4")

        XCTAssertTrue(controller.setPreferredCorner(.topRight))
        XCTAssertEqual(controller.snapshot.preferredCorner.primaryDirectionLabel, "Up")
        XCTAssertEqual(controller.snapshot.preferredCorner.secondaryDirectionLabel, "Right")
        XCTAssertEqual(controller.snapshot.preferredCorner.avoidDirectionLabel, "Down")

        XCTAssertTrue(controller.markLessonCompleted(.keepMaxInCorner))
        XCTAssertTrue(controller.markLessonCompletedByID(CornerLockStrategyLesson.monotonicEdge.rawValue))
        XCTAssertEqual(controller.snapshot.completedCount, 2)
        XCTAssertEqual(controller.snapshot.progressRatio, 0.5, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.nextRecommendedLesson, .avoidOppositeSwipe)
        XCTAssertTrue(controller.setGuideVisible(false))
        XCTAssertNil(controller.lastError)

        let reloaded = CornerLockStrategyGuideController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        XCTAssertTrue(reloaded.markLessonCompleted(.avoidOppositeSwipe))
        XCTAssertTrue(reloaded.markLessonCompleted(.recoverDisplacedMax))
        XCTAssertTrue(reloaded.snapshot.isComplete)
        XCTAssertNil(reloaded.snapshot.nextRecommendedLesson)
        XCTAssertEqual(reloaded.snapshot.summaryLabel, "Top Right · Complete")

        XCTAssertTrue(reloaded.markLessonIncomplete(.avoidOppositeSwipe))
        XCTAssertFalse(reloaded.snapshot.isComplete)
        XCTAssertEqual(reloaded.snapshot.nextRecommendedLesson, .avoidOppositeSwipe)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, CornerLockStrategyGuideSnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testInvalidLessonIDAndNoOpSaveGuard() {
        let store = CountingCornerLockStrategyGuideStore()
        let controller = CornerLockStrategyGuideController(store: store)

        XCTAssertTrue(controller.setPreferredCorner(.bottomLeft))
        XCTAssertTrue(controller.setGuideVisible(true))
        XCTAssertTrue(controller.markLessonIncomplete(.keepMaxInCorner))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertFalse(controller.markLessonCompletedByID("nonexistent"))
        XCTAssertEqual(controller.lastError, .invalidLessonID)
        XCTAssertEqual(store.saveCallCount, 0)

        controller.clearError()
        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.markLessonCompleted(.keepMaxInCorner))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.markLessonCompleted(.keepMaxInCorner))
        XCTAssertEqual(store.saveCallCount, 1)
    }

    func testSaveFailurePreservesSnapshotAndLastError() {
        let store = CountingCornerLockStrategyGuideStore()
        store.shouldFailSave = true
        let controller = CornerLockStrategyGuideController(store: store)

        XCTAssertFalse(controller.setPreferredCorner(.topLeft))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot.preferredCorner, .bottomLeft)
        XCTAssertFalse(controller.setPreferredCorner(.bottomLeft))
        XCTAssertEqual(controller.lastError, .saveFailed)

        controller.clearError()
        XCTAssertNil(controller.lastError)
    }

    func testCorruptedDataRejectedAndBlocksMutationsUntilReset() {
        let defaults = makeIsolatedDefaults()
        let key = "test.corner_lock_strategy_guide.corrupted.v1"
        let store = UserDefaultsCornerLockStrategyGuideStore(userDefaults: defaults, key: key)

        defaults.set(Data("broken-json".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? CornerLockStrategyGuideError, .corruptedData)
        }

        let invalidLessonSnapshot = CornerLockStrategyGuideSnapshot(completedLessonIDs: ["unknownLesson"])
        defaults.set(try! JSONEncoder().encode(invalidLessonSnapshot), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? CornerLockStrategyGuideError, .corruptedData)
        }

        let counting = CountingCornerLockStrategyGuideStore()
        counting.shouldFailLoad = true
        let controller = CornerLockStrategyGuideController(store: counting)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setPreferredCorner(.topRight))
        XCTAssertFalse(controller.setGuideVisible(false))
        XCTAssertFalse(controller.markLessonCompleted(.keepMaxInCorner))
        XCTAssertFalse(controller.markLessonIncomplete(.keepMaxInCorner))
        XCTAssertFalse(controller.markLessonCompletedByID("nonexistent"))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setPreferredCorner(.topLeft))
        XCTAssertEqual(counting.saveCallCount, 0)

        controller.reset()
        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.setPreferredCorner(.topRight))
        XCTAssertEqual(counting.saveCallCount, 1)
    }
}

private final class CountingCornerLockStrategyGuideStore: CornerLockStrategyGuideStore {
    var snapshot: CornerLockStrategyGuideSnapshot?
    var saveCallCount = 0
    var shouldFailLoad = false
    var shouldFailSave = false

    func load() throws -> CornerLockStrategyGuideSnapshot? {
        if shouldFailLoad {
            throw CornerLockStrategyGuideError.corruptedData
        }
        return snapshot
    }

    func save(_ snapshot: CornerLockStrategyGuideSnapshot) throws {
        saveCallCount += 1
        if shouldFailSave {
            throw CornerLockStrategyGuideError.saveFailed
        }
        self.snapshot = snapshot
    }

    func clear() {
        snapshot = nil
        shouldFailLoad = false
    }
}
