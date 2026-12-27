import XCTest
@testable import PuzzleGameCore

final class BoardFlipPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsAndNoOpSaveGuard() {
        let store = InMemoryBoardFlipPreferencesStore()
        let controller = BoardFlipPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertFalse(controller.snapshot.mirrorHorizontally)
        XCTAssertFalse(controller.snapshot.mirrorVertically)
        XCTAssertFalse(controller.snapshot.applyToNewGamesOnly)
        XCTAssertTrue(controller.snapshot.showMirroredBadge)
        XCTAssertFalse(controller.snapshot.isMirrored)
        XCTAssertFalse(controller.snapshot.shouldDisplayBadge)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setMirrorHorizontally(false))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setMirrorHorizontally(true))
        XCTAssertTrue(controller.snapshot.isMirrored)
        XCTAssertTrue(controller.snapshot.shouldDisplayBadge)
        XCTAssertEqual(store.saveCallCount, 1)
    }

    func testCoordinateMapping() {
        let horizontal = BoardFlipPreferencesSnapshot(mirrorHorizontally: true, mirrorVertically: false)
        XCTAssertEqual(horizontal.mappedColumn(column: 0, gridSize: 4), 3)
        XCTAssertEqual(horizontal.mappedColumn(column: 3, gridSize: 4), 0)
        XCTAssertEqual(horizontal.mappedRow(row: 1, gridSize: 4), 1)
        XCTAssertEqual(horizontal.mappedColumn(column: -1, gridSize: 4), -1)
        XCTAssertEqual(horizontal.mappedColumn(column: 2, gridSize: 0), 2)

        let both = BoardFlipPreferencesSnapshot(mirrorHorizontally: true, mirrorVertically: true, showMirroredBadge: false)
        XCTAssertEqual(both.mappedColumn(column: 1, gridSize: 4), 2)
        XCTAssertEqual(both.mappedRow(row: 0, gridSize: 4), 3)
        XCTAssertEqual(both.mappedColumn(column: 4, gridSize: 4), 4)
        XCTAssertEqual(both.mappedRow(row: 4, gridSize: 4), 4)
        XCTAssertEqual(both.mappedRow(row: 1, gridSize: -4), 1)
        XCTAssertTrue(both.isMirrored)
        XCTAssertFalse(both.shouldDisplayBadge)
    }

    func testDirectionMapping() {
        let standard = BoardFlipPreferencesSnapshot.default
        XCTAssertEqual(standard.mappedDirection(.left), .left)
        XCTAssertEqual(standard.mappedDirection(.right), .right)
        XCTAssertEqual(standard.mappedDirection(.up), .up)
        XCTAssertEqual(standard.mappedDirection(.down), .down)

        let horizontal = BoardFlipPreferencesSnapshot(mirrorHorizontally: true, mirrorVertically: false)
        XCTAssertEqual(horizontal.mappedDirection(.left), .right)
        XCTAssertEqual(horizontal.mappedDirection(.right), .left)
        XCTAssertEqual(horizontal.mappedDirection(.up), .up)
        XCTAssertEqual(horizontal.mappedDirection(.down), .down)

        let vertical = BoardFlipPreferencesSnapshot(mirrorHorizontally: false, mirrorVertically: true)
        XCTAssertEqual(vertical.mappedDirection(.left), .left)
        XCTAssertEqual(vertical.mappedDirection(.right), .right)
        XCTAssertEqual(vertical.mappedDirection(.up), .down)
        XCTAssertEqual(vertical.mappedDirection(.down), .up)

        let both = BoardFlipPreferencesSnapshot(mirrorHorizontally: true, mirrorVertically: true)
        XCTAssertEqual(both.mappedDirection(.left), .right)
        XCTAssertEqual(both.mappedDirection(.right), .left)
        XCTAssertEqual(both.mappedDirection(.up), .down)
        XCTAssertEqual(both.mappedDirection(.down), .up)
    }

    func testUserDefaultsRoundTripAndCorruptedDecoding() throws {
        let suiteName = "BoardFlipPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "boardFlip.test"
        let store = UserDefaultsBoardFlipPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = BoardFlipPreferencesSnapshot(
            mirrorHorizontally: true,
            mirrorVertically: true,
            applyToNewGamesOnly: true,
            showMirroredBadge: false
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        defaults.set(Data("invalid-json".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            guard case BoardFlipPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryBoardFlipPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = BoardFlipPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setMirrorVertically(true))
        XCTAssertFalse(controller.snapshot.mirrorVertically)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
