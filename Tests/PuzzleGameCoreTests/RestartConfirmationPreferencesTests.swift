import XCTest
@testable import PuzzleGameCore

final class RestartConfirmationPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryRestartConfirmationPreferencesStore()
        let controller = RestartConfirmationPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.mode, .afterMoveCount)
        XCTAssertEqual(controller.snapshot.minMovesThreshold, 25)
        XCTAssertEqual(controller.snapshot.minTileThreshold, 512)
        XCTAssertFalse(controller.snapshot.requireHoldToConfirm)
        XCTAssertTrue(controller.snapshot.showRunSummary)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setMode(.afterMoveCount))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setMinMovesThreshold(999))
        XCTAssertEqual(controller.snapshot.minMovesThreshold, RestartConfirmationBounds.maxMovesThreshold)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setMinMovesThreshold(1))
        XCTAssertEqual(controller.snapshot.minMovesThreshold, RestartConfirmationBounds.minMovesThreshold)

        XCTAssertTrue(controller.setMinTileThreshold(16384))
        XCTAssertEqual(controller.snapshot.minTileThreshold, RestartConfirmationBounds.maxTileThreshold)

        XCTAssertTrue(controller.setMinTileThreshold(8))
        XCTAssertEqual(controller.snapshot.minTileThreshold, RestartConfirmationBounds.minTileThreshold)
    }

    func testShouldConfirmRestartMatrix() {
        let off = RestartConfirmationPreferencesSnapshot(mode: .off)
        XCTAssertFalse(off.shouldConfirmRestart(moves: 100, highestTile: 2048))

        let afterMoves = RestartConfirmationPreferencesSnapshot(mode: .afterMoveCount, minMovesThreshold: 20)
        XCTAssertFalse(afterMoves.shouldConfirmRestart(moves: 19, highestTile: 2048))
        XCTAssertTrue(afterMoves.shouldConfirmRestart(moves: 20, highestTile: 16))

        let afterTile = RestartConfirmationPreferencesSnapshot(mode: .afterHighTile, minTileThreshold: 512)
        XCTAssertFalse(afterTile.shouldConfirmRestart(moves: 200, highestTile: 256))
        XCTAssertTrue(afterTile.shouldConfirmRestart(moves: 5, highestTile: 512))

        let always = RestartConfirmationPreferencesSnapshot(mode: .always)
        XCTAssertTrue(always.shouldConfirmRestart(moves: 0, highestTile: 2))
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.restartConfirmationPreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsRestartConfirmationPreferencesStore(defaults: defaults)
        let snapshot = RestartConfirmationPreferencesSnapshot(
            mode: .afterHighTile,
            minMovesThreshold: 40,
            minTileThreshold: 1024,
            requireHoldToConfirm: true,
            showRunSummary: false
        )

        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidMoves = Data(#"{"minMovesThreshold":999}"#.utf8)
        defaults.set(invalidMoves, forKey: UserDefaultsRestartConfirmationPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidTile = Data(#"{"minTileThreshold":32}"#.utf8)
        defaults.set(invalidTile, forKey: UserDefaultsRestartConfirmationPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemoryRestartConfirmationPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = RestartConfirmationPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setMode(.always))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.mode, .afterMoveCount)

        XCTAssertTrue(controller.setRequireHoldToConfirm(true))
        XCTAssertNil(controller.error)
        XCTAssertTrue(controller.snapshot.requireHoldToConfirm)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
