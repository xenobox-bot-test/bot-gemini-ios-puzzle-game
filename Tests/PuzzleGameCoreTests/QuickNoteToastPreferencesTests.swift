import XCTest
@testable import PuzzleGameCore

final class QuickNoteToastPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryQuickNoteToastPreferencesStore()
        let controller = QuickNoteToastPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.mode, .standard)
        XCTAssertEqual(controller.snapshot.position, .aboveBoard)
        XCTAssertEqual(controller.snapshot.durationMs, 1600)
        XCTAssertEqual(controller.snapshot.maxVisibleCount, 2)
        XCTAssertTrue(controller.snapshot.stackVertically)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setMode(.standard))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setDurationMs(9000))
        XCTAssertEqual(controller.snapshot.durationMs, QuickNoteToastBounds.maxDurationMs)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setDurationMs(100))
        XCTAssertEqual(controller.snapshot.durationMs, QuickNoteToastBounds.minDurationMs)

        XCTAssertTrue(controller.setMaxVisibleCount(10))
        XCTAssertEqual(controller.snapshot.maxVisibleCount, QuickNoteToastBounds.maxMaxVisibleCount)

        XCTAssertTrue(controller.setMaxVisibleCount(0))
        XCTAssertEqual(controller.snapshot.maxVisibleCount, QuickNoteToastBounds.minMaxVisibleCount)
    }

    func testVisibleToastCountCalculation() {
        let off = QuickNoteToastPreferencesSnapshot(mode: .off, maxVisibleCount: 3)
        XCTAssertEqual(off.visibleToastCount(pendingCount: 5), 0)

        let standard = QuickNoteToastPreferencesSnapshot(mode: .standard, maxVisibleCount: 2)
        XCTAssertEqual(standard.visibleToastCount(pendingCount: 0), 0)
        XCTAssertEqual(standard.visibleToastCount(pendingCount: -1), 0)
        XCTAssertEqual(standard.visibleToastCount(pendingCount: 1), 1)
        XCTAssertEqual(standard.visibleToastCount(pendingCount: 4), 2)
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.quickNoteToastPreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsQuickNoteToastPreferencesStore(defaults: defaults)
        let snapshot = QuickNoteToastPreferencesSnapshot(
            mode: .minimal,
            position: .top,
            durationMs: 2200,
            maxVisibleCount: 3,
            stackVertically: false
        )

        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidDuration = Data(#"{"durationMs":9999}"#.utf8)
        defaults.set(invalidDuration, forKey: UserDefaultsQuickNoteToastPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidMaxVisible = Data(#"{"maxVisibleCount":5}"#.utf8)
        defaults.set(invalidMaxVisible, forKey: UserDefaultsQuickNoteToastPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemoryQuickNoteToastPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = QuickNoteToastPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setPosition(.bottom))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.position, .aboveBoard)

        XCTAssertTrue(controller.setStackVertically(false))
        XCTAssertNil(controller.error)
        XCTAssertFalse(controller.snapshot.stackVertically)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
