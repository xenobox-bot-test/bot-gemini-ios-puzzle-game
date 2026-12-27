import XCTest
@testable import PuzzleGameCore

final class BerylCornerPinPreferencesTests: XCTestCase {
    func testBoundsClampAndNormalizeNegativeZero() {
        XCTAssertEqual(
            BerylCornerPinBounds.clampPinSizePoints(1.0),
            BerylCornerPinBounds.minPinSizePoints
        )
        XCTAssertEqual(
            BerylCornerPinBounds.clampPinSizePoints(40.0),
            BerylCornerPinBounds.maxPinSizePoints
        )
        XCTAssertEqual(
            BerylCornerPinBounds.clampPinSizePoints(.nan),
            BerylCornerPinBounds.defaultPinSizePoints
        )
        XCTAssertEqual(
            BerylCornerPinBounds.clampPinSizePoints(.infinity),
            BerylCornerPinBounds.defaultPinSizePoints
        )

        XCTAssertEqual(BerylCornerPinBounds.clampClarityOpacity(-0.3), 0.0)
        XCTAssertEqual(BerylCornerPinBounds.clampClarityOpacity(1.6), 1.0)
        XCTAssertEqual(
            BerylCornerPinBounds.clampClarityOpacity(.nan),
            BerylCornerPinBounds.defaultClarityOpacity
        )
        XCTAssertFalse(BerylCornerPinBounds.clampClarityOpacity(-0.0).sign == .minus)
    }

    func testEffectivePinSizeAndCornerInsetGuards() {
        let snapshot = BerylCornerPinPreferencesSnapshot(
            pinShape: .octagon,
            pinSizePoints: 10.0,
            clarityOpacity: 0.7,
            hideOnCompactBoardsEnabled: true
        )
        XCTAssertEqual(snapshot.effectivePinSizePoints(isCompactBoard: true), 0.0)
        XCTAssertEqual(snapshot.effectivePinSizePoints(isCompactBoard: false), 11.5, accuracy: 0.0001)

        XCTAssertEqual(snapshot.cornerInsetPoints(boardCornerRadius: 10.0), 6.0, accuracy: 0.0001)
        XCTAssertEqual(
            snapshot.cornerInsetPoints(boardCornerRadius: 200.0),
            BerylCornerPinBounds.maxInsetPoints,
            accuracy: 0.0001
        )
        XCTAssertEqual(snapshot.cornerInsetPoints(boardCornerRadius: .nan), 2.5, accuracy: 0.0001)
        XCTAssertEqual(
            snapshot.cornerInsetPoints(boardCornerRadius: .infinity),
            BerylCornerPinBounds.maxInsetPoints,
            accuracy: 0.0001
        )
        XCTAssertEqual(snapshot.cornerInsetPoints(boardCornerRadius: -10.0), 2.5, accuracy: 0.0001)
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = BerylCornerPinPreferencesSnapshot(
            pinShape: .cabochon,
            pinSizePoints: 14.0,
            clarityOpacity: 0.85,
            hideOnCompactBoardsEnabled: true
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(BerylCornerPinPreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidSize = Data(
            #"{"pinShape":"diamond","pinSizePoints":30.0,"clarityOpacity":0.7,"hideOnCompactBoardsEnabled":false}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(BerylCornerPinPreferencesSnapshot.self, from: invalidSize)
        )

        let invalidOpacity = Data(
            #"{"pinShape":"diamond","pinSizePoints":10.0,"clarityOpacity":-0.1,"hideOnCompactBoardsEnabled":false}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(BerylCornerPinPreferencesSnapshot.self, from: invalidOpacity)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "BerylCornerPinTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsBerylCornerPinPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = BerylCornerPinPreferencesSnapshot(
            pinShape: .octagon,
            pinSizePoints: 16.0,
            clarityOpacity: 0.55,
            hideOnCompactBoardsEnabled: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsBerylCornerPinPreferencesStore.defaultStorageKey)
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
        let store = InMemoryBerylCornerPinPreferencesStore()
        let controller = BerylCornerPinPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setPinShape(.cabochon)
        controller.setPinSizePoints(18.0)
        controller.setClarityOpacity(0.9)
        controller.setHideOnCompactBoardsEnabled(true)
        XCTAssertEqual(controller.snapshot.pinShape, .cabochon)
        XCTAssertEqual(controller.snapshot.pinSizePoints, 18.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.clarityOpacity, 0.9, accuracy: 0.0001)
        XCTAssertTrue(controller.snapshot.hideOnCompactBoardsEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setPinShape(.octagon)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.pinShape, .cabochon)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
