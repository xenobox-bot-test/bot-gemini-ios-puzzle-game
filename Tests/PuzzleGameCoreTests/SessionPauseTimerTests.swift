import Foundation
import XCTest
@testable import PuzzleGameCore

final class SessionPauseTimerTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.session.pause.timer.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testLifecycleAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.session_pause_timer.v1"
        let store = UserDefaultsSessionPauseTimerStore(userDefaults: defaults, key: key)
        let controller = SessionPauseTimerController(store: store)

        XCTAssertTrue(controller.recordElapsed(seconds: 45))
        XCTAssertTrue(controller.pause())
        XCTAssertTrue(controller.recordElapsed(seconds: 20))
        XCTAssertTrue(controller.resume())
        XCTAssertTrue(controller.recordElapsed(seconds: 15))
        XCTAssertEqual(controller.snapshot.activeElapsedSeconds, 60)
        XCTAssertEqual(controller.snapshot.totalPausedSeconds, 20)
        XCTAssertEqual(controller.snapshot.totalWallClockSeconds, 80)
        XCTAssertEqual(controller.snapshot.pauseCount, 1)

        let reloaded = SessionPauseTimerController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        XCTAssertTrue(reloaded.complete())
        XCTAssertFalse(reloaded.pause())
        XCTAssertEqual(reloaded.lastError, .invalidStateTransition)
        XCTAssertFalse(reloaded.resume())
        XCTAssertFalse(reloaded.recordElapsed(seconds: 5))

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, SessionPauseTimerSnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationOverflowAndNoOpSaveGuard() {
        let store = CountingSessionPauseTimerStore()
        let controller = SessionPauseTimerController(store: store)

        XCTAssertTrue(controller.resume())
        XCTAssertTrue(controller.recordElapsed(seconds: 0))
        XCTAssertTrue(controller.setAutoPause(enabled: true, idleSeconds: 120))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertFalse(controller.recordElapsed(seconds: -5))
        XCTAssertEqual(controller.lastError, .invalidDuration)
        XCTAssertFalse(controller.setAutoPause(enabled: true, idleSeconds: 5))
        XCTAssertEqual(controller.lastError, .invalidDuration)
        XCTAssertFalse(controller.setAutoPause(enabled: true, idleSeconds: 9999))
        XCTAssertEqual(controller.lastError, .invalidDuration)
        XCTAssertEqual(store.saveCallCount, 0)

        let maxStore = CountingSessionPauseTimerStore()
        maxStore.snapshot = SessionPauseTimerSnapshot(activeElapsedSeconds: Int.max - 2, pauseCount: Int.max)
        let maxController = SessionPauseTimerController(store: maxStore)
        XCTAssertFalse(maxController.recordElapsed(seconds: 10))
        XCTAssertEqual(maxController.lastError, .counterOverflow)
        maxController.clearError()
        XCTAssertFalse(maxController.pause())
        XCTAssertEqual(maxController.lastError, .counterOverflow)
    }

    func testCorruptedDataRejectedAndBlocksMutationsUntilReset() {
        let defaults = makeIsolatedDefaults()
        let key = "test.session_pause_timer.corrupted.v1"
        let store = UserDefaultsSessionPauseTimerStore(userDefaults: defaults, key: key)

        defaults.set(Data("bad-json".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? SessionPauseTimerError, .corruptedData)
        }

        let negativeElapsed = SessionPauseTimerSnapshot(activeElapsedSeconds: -1)
        defaults.set(try! JSONEncoder().encode(negativeElapsed), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? SessionPauseTimerError, .corruptedData)
        }

        let counting = CountingSessionPauseTimerStore()
        counting.shouldFailLoad = true
        let controller = SessionPauseTimerController(store: counting)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.pause())
        XCTAssertFalse(controller.resume())
        XCTAssertFalse(controller.complete())
        XCTAssertFalse(controller.recordElapsed(seconds: 10))
        XCTAssertFalse(controller.setAutoPause(enabled: false))
        XCTAssertEqual(counting.saveCallCount, 0)

        controller.reset()
        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.pause())
        XCTAssertEqual(counting.saveCallCount, 1)
    }

    func testSaveFailurePreservesSnapshotAndLastError() {
        let store = CountingSessionPauseTimerStore()
        store.shouldFailSave = true
        let controller = SessionPauseTimerController(store: store)

        XCTAssertFalse(controller.pause())
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot.state, .running)
        controller.clearError()
        XCTAssertNil(controller.lastError)
    }
}

private final class CountingSessionPauseTimerStore: SessionPauseTimerStore {
    var snapshot: SessionPauseTimerSnapshot?
    var saveCallCount = 0
    var shouldFailLoad = false
    var shouldFailSave = false

    func load() throws -> SessionPauseTimerSnapshot? {
        if shouldFailLoad {
            throw SessionPauseTimerError.corruptedData
        }
        return snapshot
    }

    func save(_ snapshot: SessionPauseTimerSnapshot) throws {
        saveCallCount += 1
        if shouldFailSave {
            throw SessionPauseTimerError.saveFailed
        }
        self.snapshot = snapshot
    }

    func clear() {
        snapshot = nil
        shouldFailLoad = false
    }
}
