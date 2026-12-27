import XCTest
@testable import PuzzleGameCore

final class MoveHistoryStripPreferencesTests: XCTestCase {
    func testSnapshotClampingAndFiniteOpacity() {
        let clamped = MoveHistoryStripPreferencesSnapshot(
            isEnabled: true,
            placement: .top,
            visibleCount: 50,
            opacityPercent: 5,
            highlightMergeMoves: false
        )
        XCTAssertEqual(clamped.visibleCount, MoveHistoryStripBounds.maxVisibleCount)
        XCTAssertEqual(clamped.opacityPercent, MoveHistoryStripBounds.minOpacityPercent)
        XCTAssertEqual(clamped.displayedMoveCount(totalMoves: 20), 12)
        XCTAssertEqual(clamped.displayedMoveCount(totalMoves: 4), 4)
        XCTAssertEqual(clamped.displayedMoveCount(totalMoves: 0), 0)

        let standard = MoveHistoryStripPreferencesSnapshot(
            isEnabled: true,
            placement: .bottom,
            visibleCount: 5,
            opacityPercent: 100
        )
        XCTAssertEqual(standard.fadeOpacity(forAgeIndex: .nan), 0)
        XCTAssertEqual(standard.fadeOpacity(forAgeIndex: .infinity), 0)
        XCTAssertEqual(standard.fadeOpacity(forAgeIndex: -1), 0)
        XCTAssertEqual(standard.fadeOpacity(forAgeIndex: 0), 1.0, accuracy: 0.0001)
        XCTAssertEqual(standard.fadeOpacity(forAgeIndex: 2.5), 0.675, accuracy: 0.0001)
        XCTAssertEqual(standard.fadeOpacity(forAgeIndex: 5), 0)

        let hidden = MoveHistoryStripPreferencesSnapshot(isEnabled: true, placement: .hidden)
        XCTAssertEqual(hidden.displayedMoveCount(totalMoves: 10), 0)
        XCTAssertEqual(hidden.fadeOpacity(forAgeIndex: 0), 0)
    }

    func testCodableRoundTripAndValidationErrors() throws {
        let snapshot = MoveHistoryStripPreferencesSnapshot(
            isEnabled: true,
            placement: .top,
            visibleCount: 8,
            opacityPercent: 75,
            highlightMergeMoves: false
        )
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(MoveHistoryStripPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, snapshot)

        let invalidCount = """
        {"isEnabled":true,"placement":"bottom","visibleCount":1,"opacityPercent":85,"highlightMergeMoves":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(MoveHistoryStripPreferencesSnapshot.self, from: invalidCount))

        let invalidOpacity = """
        {"isEnabled":true,"placement":"bottom","visibleCount":6,"opacityPercent":120,"highlightMergeMoves":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(MoveHistoryStripPreferencesSnapshot.self, from: invalidOpacity))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "MoveHistoryStripPreferencesTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsMoveHistoryStripPreferencesStore(userDefaults: defaults, storageKey: "test.moveHistory")
        XCTAssertEqual(store.load(), .success(nil))

        let custom = MoveHistoryStripPreferencesSnapshot(
            isEnabled: true,
            placement: .top,
            visibleCount: 9,
            opacityPercent: 60,
            highlightMergeMoves: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(store.load(), .success(custom))

        defaults.set(Data("corrupt".utf8), forKey: "test.moveHistory")
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testControllerNoOpRecoveryAndReset() {
        let store = InMemoryMoveHistoryStripPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = MoveHistoryStripPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setPlacement(.bottom))
        XCTAssertEqual(store.saveCount, 0)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setPlacement(.top))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.placement, .bottom)

        XCTAssertTrue(controller.setVisibleCount(10))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.visibleCount, 10)
        XCTAssertEqual(store.saveCount, 1)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }

    @MainActor
    func testHiddenPlacementSyncsWithEnabledToggle() {
        let store = InMemoryMoveHistoryStripPreferencesStore()
        let controller = MoveHistoryStripPreferencesController(store: store)
        XCTAssertTrue(controller.snapshot.isEffectivelyVisible)

        XCTAssertTrue(controller.setPlacement(.hidden))
        XCTAssertFalse(controller.snapshot.isEnabled)
        XCTAssertEqual(controller.snapshot.placement, .hidden)
        XCTAssertFalse(controller.snapshot.isEffectivelyVisible)
        XCTAssertEqual(controller.snapshot.displayedMoveCount(totalMoves: 8), 0)

        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertTrue(controller.snapshot.isEnabled)
        XCTAssertEqual(controller.snapshot.placement, .bottom)
        XCTAssertTrue(controller.snapshot.isEffectivelyVisible)
        XCTAssertEqual(controller.snapshot.displayedMoveCount(totalMoves: 8), 6)

        XCTAssertTrue(controller.setPlacement(.top))
        XCTAssertTrue(controller.snapshot.isEnabled)
        XCTAssertEqual(controller.snapshot.placement, .top)
    }
}
