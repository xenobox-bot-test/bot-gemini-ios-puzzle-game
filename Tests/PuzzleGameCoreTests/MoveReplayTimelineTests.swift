import Foundation
import XCTest
@testable import PuzzleGameCore

final class MoveReplayTimelineTests: XCTestCase {
    func testAppendTrimAndPlaybackNavigation() {
        let controller = MoveReplayTimelineController(store: InMemoryMoveReplayTimelineStore(), maxSteps: 2)
        controller.append(direction: .left, scoreAfter: 4, scoreDelta: 4, highestTile: 4, cells: [[4, 0], [0, 0]])
        controller.append(direction: .up, scoreAfter: 12, scoreDelta: 8, highestTile: 8, cells: [[8, 0], [0, 0]])
        controller.append(direction: .right, scoreAfter: 28, scoreDelta: 16, highestTile: 16, cells: [[0, 16], [0, 0]])

        XCTAssertEqual(controller.snapshot.steps.count, 2)
        XCTAssertEqual(controller.snapshot.currentIndex, 1)
        XCTAssertEqual(controller.snapshot.currentStep?.scoreAfter, 28)

        controller.stepBackward()
        XCTAssertEqual(controller.snapshot.currentIndex, 0)
        XCTAssertEqual(controller.snapshot.currentStep?.scoreAfter, 12)
        XCTAssertFalse(controller.snapshot.canStepBackward)
        XCTAssertTrue(controller.snapshot.canStepForward)

        controller.togglePlayback()
        XCTAssertTrue(controller.snapshot.isPlaying)

        controller.stepForward()
        XCTAssertEqual(controller.snapshot.currentIndex, 1)
        XCTAssertFalse(controller.snapshot.canStepForward)
    }

    func testUserDefaultsPersistenceAndCorruptionRecovery() {
        let suiteName = "MoveReplayTimelineTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.move_replay_timeline.v1"
        let first = MoveReplayTimelineController(
            store: UserDefaultsMoveReplayTimelineStore(userDefaults: defaults, key: key)
        )
        first.append(direction: .down, scoreAfter: 64, scoreDelta: 16, highestTile: 32, cells: [[32, 0], [0, 0]])

        let second = MoveReplayTimelineController(
            store: UserDefaultsMoveReplayTimelineStore(userDefaults: defaults, key: key)
        )
        XCTAssertEqual(second.snapshot.steps.count, 1)
        XCTAssertEqual(second.snapshot.currentStep?.scoreAfter, 64)
        XCTAssertFalse(second.snapshot.isPlaying)

        defaults.set(Data("corrupted".utf8), forKey: key)
        let broken = MoveReplayTimelineController(
            store: UserDefaultsMoveReplayTimelineStore(userDefaults: defaults, key: key)
        )
        XCTAssertEqual(broken.lastError, .corruptedData)
        broken.append(direction: .left, scoreAfter: 4, scoreDelta: 4, highestTile: 4, cells: [[4, 0], [0, 0]])
        XCTAssertEqual(broken.lastError, .corruptedData)
        XCTAssertTrue(broken.snapshot.steps.isEmpty)
        XCTAssertEqual(defaults.data(forKey: key), Data("corrupted".utf8))
        broken.reset()
        XCTAssertNil(broken.lastError)
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        let store = InMemoryMoveReplayTimelineStore()
        let controller = MoveReplayTimelineController(store: store, maxSteps: 5)
        controller.append(direction: .left, scoreAfter: 4, scoreDelta: 4, highestTile: 4, cells: [[4, 0], [0, 0]])
        XCTAssertEqual(controller.snapshot.steps.count, 1)

        store.shouldThrowOnSave = true
        controller.append(direction: .up, scoreAfter: 12, scoreDelta: 8, highestTile: 8, cells: [[8, 0], [0, 0]])
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot.steps.count, 1)
        XCTAssertEqual(controller.snapshot.currentStep?.scoreAfter, 4)

        controller.togglePlayback()
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertFalse(controller.snapshot.isPlaying)
    }

    func testNoOpSeekPreservesLastErrorAndSkipsSave() {
        final class CountingStore: MoveReplayTimelineStore {
            var stored: MoveReplayTimelineSnapshot?
            var shouldThrowOnSave = false
            var saveCalls = 0

            func load() throws -> MoveReplayTimelineSnapshot? {
                stored
            }

            func save(_ snapshot: MoveReplayTimelineSnapshot) throws {
                saveCalls += 1
                if shouldThrowOnSave {
                    throw MoveReplayTimelineError.saveFailed
                }
                stored = snapshot
            }

            func clear() {
                stored = nil
                shouldThrowOnSave = false
            }
        }

        let store = CountingStore()
        let controller = MoveReplayTimelineController(store: store, maxSteps: 10)
        controller.append(direction: .left, scoreAfter: 4, scoreDelta: 4, highestTile: 4, cells: [[4, 0], [0, 0]])
        controller.append(direction: .right, scoreAfter: 12, scoreDelta: 8, highestTile: 8, cells: [[8, 0], [0, 0]])
        XCTAssertEqual(controller.snapshot.currentIndex, 1)

        store.shouldThrowOnSave = true
        controller.stepBackward()
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot.currentIndex, 1)
        let savesBeforeNoOp = store.saveCalls

        store.shouldThrowOnSave = false
        controller.seek(to: 1)
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, savesBeforeNoOp)

        controller.seek(to: 99)
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, savesBeforeNoOp)

        controller.seek(to: 0)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot.currentIndex, 0)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewProgressLabel() {
        let empty = MoveReplayTimelineCardView(snapshot: MoveReplayTimelineSnapshot())
        XCTAssertEqual(empty.progressLabel, "Replay: 0 steps")
    }
    #endif
}
