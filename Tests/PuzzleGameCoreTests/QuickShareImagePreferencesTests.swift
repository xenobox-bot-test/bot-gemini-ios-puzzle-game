import XCTest
@testable import PuzzleGameCore

final class QuickShareImagePreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryQuickShareImagePreferencesStore()
        let controller = QuickShareImagePreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.theme, .classic)
        XCTAssertEqual(controller.snapshot.qualityPercent, 85)
        XCTAssertTrue(controller.snapshot.showDateStamp)
        XCTAssertTrue(controller.snapshot.showMoveCount)
        XCTAssertTrue(controller.snapshot.showBestTileBadge)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setTheme(.classic))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setQualityPercent(150))
        XCTAssertEqual(controller.snapshot.qualityPercent, QuickShareImageBounds.maxQualityPercent)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setQualityPercent(10))
        XCTAssertEqual(controller.snapshot.qualityPercent, QuickShareImageBounds.minQualityPercent)
    }

    func testCompressionQualityCalculation() {
        let snapshot = QuickShareImagePreferencesSnapshot(theme: .vibrant, qualityPercent: 80)
        XCTAssertEqual(snapshot.compressionQuality(), 0.8, accuracy: 0.0001)
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.quickShareImagePreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsQuickShareImagePreferencesStore(defaults: defaults)
        let snapshot = QuickShareImagePreferencesSnapshot(
            theme: .vibrant,
            qualityPercent: 95,
            showDateStamp: false,
            showMoveCount: true,
            showBestTileBadge: false
        )

        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidLow = Data(#"{"qualityPercent":40}"#.utf8)
        defaults.set(invalidLow, forKey: UserDefaultsQuickShareImagePreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidHigh = Data(#"{"qualityPercent":120}"#.utf8)
        defaults.set(invalidHigh, forKey: UserDefaultsQuickShareImagePreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemoryQuickShareImagePreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = QuickShareImagePreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setTheme(.minimal))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.theme, .classic)

        XCTAssertTrue(controller.setShowDateStamp(false))
        XCTAssertNil(controller.error)
        XCTAssertFalse(controller.snapshot.showDateStamp)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
