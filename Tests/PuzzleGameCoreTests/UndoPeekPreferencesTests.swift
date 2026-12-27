import XCTest
@testable import PuzzleGameCore

final class UndoPeekPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryUndoPeekPreferencesStore()
        let controller = UndoPeekPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.mode, .previewBeforeConfirm)
        XCTAssertEqual(controller.snapshot.peekDurationSeconds, 2)
        XCTAssertEqual(controller.snapshot.overlayOpacityPercent, 55)
        XCTAssertTrue(controller.snapshot.highlightChangedTiles)
        XCTAssertTrue(controller.snapshot.showScoreDeltaBadge)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setMode(.previewBeforeConfirm))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setPeekDurationSeconds(20))
        XCTAssertEqual(controller.snapshot.peekDurationSeconds, UndoPeekBounds.maxPeekDurationSeconds)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setPeekDurationSeconds(0))
        XCTAssertEqual(controller.snapshot.peekDurationSeconds, UndoPeekBounds.minPeekDurationSeconds)

        XCTAssertTrue(controller.setOverlayOpacityPercent(150))
        XCTAssertEqual(controller.snapshot.overlayOpacityPercent, UndoPeekBounds.maxOverlayOpacityPercent)

        XCTAssertTrue(controller.setOverlayOpacityPercent(5))
        XCTAssertEqual(controller.snapshot.overlayOpacityPercent, UndoPeekBounds.minOverlayOpacityPercent)
    }

    func testShouldShowPreviewMatrix() {
        let off = UndoPeekPreferencesSnapshot(mode: .off)
        XCTAssertFalse(off.shouldShowPreview(canUndo: true, isHolding: true))

        let hold = UndoPeekPreferencesSnapshot(mode: .holdToPeek)
        XCTAssertFalse(hold.shouldShowPreview(canUndo: false, isHolding: true))
        XCTAssertFalse(hold.shouldShowPreview(canUndo: true, isHolding: false))
        XCTAssertTrue(hold.shouldShowPreview(canUndo: true, isHolding: true))

        let preview = UndoPeekPreferencesSnapshot(mode: .previewBeforeConfirm)
        XCTAssertFalse(preview.shouldShowPreview(canUndo: false, isHolding: false))
        XCTAssertTrue(preview.shouldShowPreview(canUndo: true, isHolding: false))
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.undoPeekPreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsUndoPeekPreferencesStore(defaults: defaults)
        let snapshot = UndoPeekPreferencesSnapshot(
            mode: .holdToPeek,
            peekDurationSeconds: 4,
            overlayOpacityPercent: 70,
            highlightChangedTiles: false,
            showScoreDeltaBadge: true
        )

        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidDuration = Data(#"{"peekDurationSeconds":99}"#.utf8)
        defaults.set(invalidDuration, forKey: UserDefaultsUndoPeekPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidOpacity = Data(#"{"overlayOpacityPercent":10}"#.utf8)
        defaults.set(invalidOpacity, forKey: UserDefaultsUndoPeekPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemoryUndoPeekPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = UndoPeekPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setMode(.off))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.mode, .previewBeforeConfirm)

        XCTAssertTrue(controller.setHighlightChangedTiles(false))
        XCTAssertNil(controller.error)
        XCTAssertFalse(controller.snapshot.highlightChangedTiles)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
