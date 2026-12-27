import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardAnimationSpeedProfileTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.board.animation.speed.profile.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testPresetsReduceMotionAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.board_animation_speed_profile.v1"
        let store = UserDefaultsBoardAnimationSpeedProfileStore(userDefaults: defaults, key: key)
        let controller = BoardAnimationSpeedProfileController(store: store)

        XCTAssertEqual(controller.snapshot.preset, .normal)
        XCTAssertEqual(controller.snapshot.slideDurationMs, 120.0, accuracy: 0.001)
        XCTAssertEqual(controller.snapshot.summaryLabel, "Normal · 120ms slide")

        XCTAssertTrue(controller.selectPreset(.brisk))
        XCTAssertTrue(controller.setCustomMultiplier(0.5))
        XCTAssertEqual(controller.snapshot.slideDurationMs, 120.0 * 0.65 * 0.5, accuracy: 0.001)
        XCTAssertTrue(controller.setSystemReduceMotionEnabled(true))
        XCTAssertTrue(controller.snapshot.isReducedMotionActive)
        XCTAssertEqual(controller.snapshot.slideDurationMs, 0.0, accuracy: 0.001)
        XCTAssertEqual(controller.snapshot.summaryLabel, "Instant · Reduce Motion")

        let reloaded = BoardAnimationSpeedProfileController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        XCTAssertTrue(reloaded.setRespectReduceMotion(false))
        XCTAssertFalse(reloaded.snapshot.isReducedMotionActive)
        XCTAssertGreaterThan(reloaded.snapshot.slideDurationMs, 0.0)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, BoardAnimationSpeedProfileSnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationNoOpSaveAndSaveFailureGuards() {
        let store = CountingBoardAnimationSpeedProfileStore()
        let controller = BoardAnimationSpeedProfileController(store: store)

        XCTAssertTrue(controller.selectPreset(.normal))
        XCTAssertTrue(controller.setCustomMultiplier(1.0))
        XCTAssertTrue(controller.setRespectReduceMotion(true))
        XCTAssertTrue(controller.setSystemReduceMotionEnabled(false))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertFalse(controller.setCustomMultiplier(-0.1))
        XCTAssertEqual(controller.lastError, .invalidMultiplier)
        XCTAssertFalse(controller.setCustomMultiplier(2.5))
        XCTAssertEqual(controller.lastError, .invalidMultiplier)
        XCTAssertFalse(controller.setCustomMultiplier(.nan))
        XCTAssertEqual(controller.lastError, .invalidMultiplier)
        XCTAssertEqual(store.saveCallCount, 0)

        store.shouldFailSave = true
        XCTAssertFalse(controller.selectPreset(.relaxed))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot.preset, .normal)
        controller.clearError()
        XCTAssertNil(controller.lastError)
    }

    func testCorruptedDataRejectedAndBlocksMutationsUntilReset() {
        let defaults = makeIsolatedDefaults()
        let key = "test.board_animation_speed_profile.corrupted.v1"
        let store = UserDefaultsBoardAnimationSpeedProfileStore(userDefaults: defaults, key: key)

        defaults.set(Data("corrupt".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? BoardAnimationSpeedProfileError, .corruptedData)
        }

        let invalid = BoardAnimationSpeedProfileSnapshot(customMultiplier: 5.0)
        defaults.set(try! JSONEncoder().encode(invalid), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? BoardAnimationSpeedProfileError, .corruptedData)
        }

        let counting = CountingBoardAnimationSpeedProfileStore()
        counting.shouldFailLoad = true
        let controller = BoardAnimationSpeedProfileController(store: counting)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.selectPreset(.instant))
        XCTAssertFalse(controller.setCustomMultiplier(0.8))
        XCTAssertFalse(controller.setRespectReduceMotion(false))
        XCTAssertFalse(controller.setSystemReduceMotionEnabled(true))
        XCTAssertEqual(counting.saveCallCount, 0)

        controller.reset()
        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.selectPreset(.instant))
        XCTAssertEqual(counting.saveCallCount, 1)
    }
}

private final class CountingBoardAnimationSpeedProfileStore: BoardAnimationSpeedProfileStore {
    var snapshot: BoardAnimationSpeedProfileSnapshot?
    var saveCallCount = 0
    var shouldFailLoad = false
    var shouldFailSave = false

    func load() throws -> BoardAnimationSpeedProfileSnapshot? {
        if shouldFailLoad {
            throw BoardAnimationSpeedProfileError.corruptedData
        }
        return snapshot
    }

    func save(_ snapshot: BoardAnimationSpeedProfileSnapshot) throws {
        saveCallCount += 1
        if shouldFailSave {
            throw BoardAnimationSpeedProfileError.saveFailed
        }
        self.snapshot = snapshot
    }

    func clear() {
        snapshot = nil
        shouldFailLoad = false
    }
}
