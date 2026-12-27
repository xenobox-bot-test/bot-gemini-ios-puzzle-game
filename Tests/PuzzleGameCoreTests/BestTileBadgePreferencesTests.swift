import XCTest
@testable import PuzzleGameCore

final class BestTileBadgePreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryBestTileBadgePreferencesStore()
        let controller = BestTileBadgePreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.style, .compact)
        XCTAssertEqual(controller.snapshot.minTileValueToShow, 256)
        XCTAssertTrue(controller.snapshot.showCrownIcon)
        XCTAssertFalse(controller.snapshot.showMoveCountAtPeak)
        XCTAssertTrue(controller.snapshot.animateOnNewPeak)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setStyle(.compact))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setMinTileValueToShow(16384))
        XCTAssertEqual(controller.snapshot.minTileValueToShow, BestTileBadgeBounds.maxTileValueToShow)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setMinTileValueToShow(16))
        XCTAssertEqual(controller.snapshot.minTileValueToShow, BestTileBadgeBounds.minTileValueToShow)
    }

    func testShouldShowBadgeMatrix() {
        let hidden = BestTileBadgePreferencesSnapshot(style: .hidden, minTileValueToShow: 128)
        XCTAssertFalse(hidden.shouldShowBadge(highestTile: 2048))

        let compact = BestTileBadgePreferencesSnapshot(style: .compact, minTileValueToShow: 512)
        XCTAssertFalse(compact.shouldShowBadge(highestTile: 256))
        XCTAssertTrue(compact.shouldShowBadge(highestTile: 512))
        XCTAssertTrue(compact.shouldShowBadge(highestTile: 1024))
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.bestTileBadgePreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsBestTileBadgePreferencesStore(defaults: defaults)
        let snapshot = BestTileBadgePreferencesSnapshot(
            style: .detailed,
            minTileValueToShow: 1024,
            showCrownIcon: false,
            showMoveCountAtPeak: true,
            animateOnNewPeak: false
        )

        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidMin = Data(#"{"minTileValueToShow":32}"#.utf8)
        defaults.set(invalidMin, forKey: UserDefaultsBestTileBadgePreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidMax = Data(#"{"minTileValueToShow":16384}"#.utf8)
        defaults.set(invalidMax, forKey: UserDefaultsBestTileBadgePreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemoryBestTileBadgePreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = BestTileBadgePreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setStyle(.detailed))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.style, .compact)

        XCTAssertTrue(controller.setShowMoveCountAtPeak(true))
        XCTAssertNil(controller.error)
        XCTAssertTrue(controller.snapshot.showMoveCountAtPeak)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
