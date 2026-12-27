import XCTest
@testable import PuzzleGameCore

final class MoveNumberBadgePreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryMoveNumberBadgePreferencesStore()
        let controller = MoveNumberBadgePreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.style, .compact)
        XCTAssertEqual(controller.snapshot.warnThresholdMoves, 250)
        XCTAssertEqual(controller.snapshot.milestoneInterval, 50)
        XCTAssertFalse(controller.snapshot.showPacePerMinute)
        XCTAssertTrue(controller.snapshot.pulseOnMilestone)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setStyle(.compact))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setWarnThresholdMoves(5000))
        XCTAssertEqual(controller.snapshot.warnThresholdMoves, MoveNumberBadgeBounds.maxWarnThresholdMoves)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setWarnThresholdMoves(10))
        XCTAssertEqual(controller.snapshot.warnThresholdMoves, MoveNumberBadgeBounds.minWarnThresholdMoves)

        XCTAssertTrue(controller.setMilestoneInterval(500))
        XCTAssertEqual(controller.snapshot.milestoneInterval, MoveNumberBadgeBounds.maxMilestoneInterval)

        XCTAssertTrue(controller.setMilestoneInterval(1))
        XCTAssertEqual(controller.snapshot.milestoneInterval, MoveNumberBadgeBounds.minMilestoneInterval)
    }

    func testMilestoneAndHighMoveEvaluators() {
        let hidden = MoveNumberBadgePreferencesSnapshot(style: .hidden, warnThresholdMoves: 100, milestoneInterval: 20)
        XCTAssertFalse(hidden.shouldPulse(atMoveCount: 20))
        XCTAssertFalse(hidden.isHighMoveCount(150))

        let full = MoveNumberBadgePreferencesSnapshot(style: .full, warnThresholdMoves: 100, milestoneInterval: 25)
        XCTAssertFalse(full.shouldPulse(atMoveCount: 0))
        XCTAssertFalse(full.shouldPulse(atMoveCount: 24))
        XCTAssertTrue(full.shouldPulse(atMoveCount: 25))
        XCTAssertFalse(full.isHighMoveCount(99))
        XCTAssertTrue(full.isHighMoveCount(100))
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.moveNumberBadgePreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsMoveNumberBadgePreferencesStore(defaults: defaults)
        let snapshot = MoveNumberBadgePreferencesSnapshot(
            style: .full,
            warnThresholdMoves: 300,
            milestoneInterval: 100,
            showPacePerMinute: true,
            pulseOnMilestone: false
        )

        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidWarn = Data(#"{"warnThresholdMoves":20}"#.utf8)
        defaults.set(invalidWarn, forKey: UserDefaultsMoveNumberBadgePreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidInterval = Data(#"{"milestoneInterval":5}"#.utf8)
        defaults.set(invalidInterval, forKey: UserDefaultsMoveNumberBadgePreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemoryMoveNumberBadgePreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = MoveNumberBadgePreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setStyle(.full))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.style, .compact)

        XCTAssertTrue(controller.setShowPacePerMinute(true))
        XCTAssertNil(controller.error)
        XCTAssertTrue(controller.snapshot.showPacePerMinute)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
