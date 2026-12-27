import XCTest
@testable import PuzzleGameCore

final class GneissGridSpacingPreferencesTests: XCTestCase {
    func testBoundsClampAndNormalizeNegativeZero() {
        XCTAssertEqual(GneissGridSpacingBounds.clampCellGapPoints(-2.0), 0.0)
        XCTAssertEqual(
            GneissGridSpacingBounds.clampCellGapPoints(24.0),
            GneissGridSpacingBounds.maxCellGapPoints
        )
        XCTAssertEqual(
            GneissGridSpacingBounds.clampCellGapPoints(.nan),
            GneissGridSpacingBounds.defaultCellGapPoints
        )
        XCTAssertEqual(
            GneissGridSpacingBounds.clampCellGapPoints(.infinity),
            GneissGridSpacingBounds.defaultCellGapPoints
        )
        XCTAssertFalse(GneissGridSpacingBounds.clampCellGapPoints(-0.0).sign == .minus)

        XCTAssertEqual(GneissGridSpacingBounds.clampBoardPaddingPoints(-4.0), 0.0)
        XCTAssertEqual(
            GneissGridSpacingBounds.clampBoardPaddingPoints(50.0),
            GneissGridSpacingBounds.maxBoardPaddingPoints
        )
        XCTAssertEqual(
            GneissGridSpacingBounds.clampBoardPaddingPoints(.nan),
            GneissGridSpacingBounds.defaultBoardPaddingPoints
        )
        XCTAssertFalse(GneissGridSpacingBounds.clampBoardPaddingPoints(-0.0).sign == .minus)
    }

    func testEffectiveGapAndPaddingGuards() {
        let snapshot = GneissGridSpacingPreferencesSnapshot(
            spacingPreset: .airy,
            cellGapPoints: 10.0,
            boardPaddingPoints: 16.0,
            autoCompactEnabled: true
        )
        XCTAssertEqual(snapshot.effectiveCellGapPoints(gridDimension: 6), 13.5, accuracy: 0.0001)
        XCTAssertEqual(snapshot.effectiveCellGapPoints(gridDimension: 8), 9.45, accuracy: 0.0001)
        XCTAssertEqual(snapshot.effectiveCellGapPoints(gridDimension: -2), 13.5, accuracy: 0.0001)

        XCTAssertEqual(snapshot.effectiveBoardPaddingPoints(viewportWidth: 320.0), 12.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.effectiveBoardPaddingPoints(viewportWidth: 400.0), 16.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.effectiveBoardPaddingPoints(viewportWidth: 1024.0), 20.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.effectiveBoardPaddingPoints(viewportWidth: .infinity), 20.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.effectiveBoardPaddingPoints(viewportWidth: -.infinity), 12.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.effectiveBoardPaddingPoints(viewportWidth: .nan), 16.0, accuracy: 0.0001)
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = GneissGridSpacingPreferencesSnapshot(
            spacingPreset: .tight,
            cellGapPoints: 6.0,
            boardPaddingPoints: 18.0,
            autoCompactEnabled: false
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(GneissGridSpacingPreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidGap = Data(
            #"{"spacingPreset":"balanced","cellGapPoints":20.0,"boardPaddingPoints":12.0,"autoCompactEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(GneissGridSpacingPreferencesSnapshot.self, from: invalidGap)
        )

        let invalidPadding = Data(
            #"{"spacingPreset":"balanced","cellGapPoints":4.0,"boardPaddingPoints":-2.0,"autoCompactEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(GneissGridSpacingPreferencesSnapshot.self, from: invalidPadding)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "GneissGridSpacingTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsGneissGridSpacingPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = GneissGridSpacingPreferencesSnapshot(
            spacingPreset: .airy,
            cellGapPoints: 9.0,
            boardPaddingPoints: 20.0,
            autoCompactEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsGneissGridSpacingPreferencesStore.defaultStorageKey)
        if case .failure(let error) = store.load() {
            XCTAssertEqual(error, .corruptedData)
        } else {
            XCTFail("Expected corruptedData failure.")
        }

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(try? store.load().get(), .default)
    }

    @MainActor
    func testControllerMutationsErrorHandlingAndReset() {
        let store = InMemoryGneissGridSpacingPreferencesStore()
        let controller = GneissGridSpacingPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setSpacingPreset(.airy)
        controller.setCellGapPoints(8.0)
        controller.setBoardPaddingPoints(22.0)
        controller.setAutoCompactEnabled(false)
        XCTAssertEqual(controller.snapshot.spacingPreset, .airy)
        XCTAssertEqual(controller.snapshot.cellGapPoints, 8.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.boardPaddingPoints, 22.0, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.autoCompactEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setSpacingPreset(.tight)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.spacingPreset, .airy)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
