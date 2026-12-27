import XCTest
@testable import PuzzleGameCore

final class FirstMoveGuidePreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryFirstMoveGuidePreferencesStore()
        let controller = FirstMoveGuidePreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.trigger, .firstGameOnly)
        XCTAssertEqual(controller.snapshot.idleDelaySeconds, 4)
        XCTAssertEqual(controller.snapshot.opacityPercent, 75)
        XCTAssertTrue(controller.snapshot.dismissOnFirstValidMove)
        XCTAssertTrue(controller.snapshot.showDirectionLabel)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setTrigger(.firstGameOnly))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setIdleDelaySeconds(60))
        XCTAssertEqual(controller.snapshot.idleDelaySeconds, FirstMoveGuideBounds.maxIdleDelaySeconds)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setIdleDelaySeconds(0))
        XCTAssertEqual(controller.snapshot.idleDelaySeconds, FirstMoveGuideBounds.minIdleDelaySeconds)

        XCTAssertTrue(controller.setOpacityPercent(200))
        XCTAssertEqual(controller.snapshot.opacityPercent, FirstMoveGuideBounds.maxOpacityPercent)

        XCTAssertTrue(controller.setOpacityPercent(5))
        XCTAssertEqual(controller.snapshot.opacityPercent, FirstMoveGuideBounds.minOpacityPercent)
    }

    func testShouldShowGuideMatrix() {
        let off = FirstMoveGuidePreferencesSnapshot(trigger: .off)
        XCTAssertFalse(off.shouldShowGuide(completedGames: 0, movesInCurrentRun: 0, idleSeconds: 10))

        let firstGame = FirstMoveGuidePreferencesSnapshot(trigger: .firstGameOnly)
        XCTAssertTrue(firstGame.shouldShowGuide(completedGames: 0, movesInCurrentRun: 0, idleSeconds: 0))
        XCTAssertFalse(firstGame.shouldShowGuide(completedGames: 1, movesInCurrentRun: 0, idleSeconds: 0))
        XCTAssertFalse(firstGame.shouldShowGuide(completedGames: 0, movesInCurrentRun: 1, idleSeconds: 0))

        let everyRun = FirstMoveGuidePreferencesSnapshot(trigger: .everyNewRun)
        XCTAssertTrue(everyRun.shouldShowGuide(completedGames: 5, movesInCurrentRun: 0, idleSeconds: 0))
        XCTAssertFalse(everyRun.shouldShowGuide(completedGames: 5, movesInCurrentRun: 2, idleSeconds: 0))

        let afterIdle = FirstMoveGuidePreferencesSnapshot(trigger: .afterIdle, idleDelaySeconds: 5)
        XCTAssertFalse(afterIdle.shouldShowGuide(completedGames: 3, movesInCurrentRun: 4, idleSeconds: 4))
        XCTAssertTrue(afterIdle.shouldShowGuide(completedGames: 3, movesInCurrentRun: 4, idleSeconds: 5))
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.firstMoveGuidePreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsFirstMoveGuidePreferencesStore(defaults: defaults)
        let snapshot = FirstMoveGuidePreferencesSnapshot(
            trigger: .afterIdle,
            idleDelaySeconds: 6,
            opacityPercent: 85,
            dismissOnFirstValidMove: false,
            showDirectionLabel: true
        )

        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidDelay = Data(#"{"idleDelaySeconds":30}"#.utf8)
        defaults.set(invalidDelay, forKey: UserDefaultsFirstMoveGuidePreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidOpacity = Data(#"{"opacityPercent":10}"#.utf8)
        defaults.set(invalidOpacity, forKey: UserDefaultsFirstMoveGuidePreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemoryFirstMoveGuidePreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = FirstMoveGuidePreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setTrigger(.everyNewRun))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.trigger, .firstGameOnly)

        XCTAssertTrue(controller.setShowDirectionLabel(false))
        XCTAssertNil(controller.error)
        XCTAssertFalse(controller.snapshot.showDirectionLabel)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
