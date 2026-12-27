import XCTest
@testable import PuzzleGameCore

final class SundialThemePreferencesTests: XCTestCase {
    func testSnapshotClampsOutOfRangeValues() {
        let low = SundialThemePreferencesSnapshot(
            isEnabled: true,
            palette: .coastal,
            dawnHour: 1,
            duskHour: 10,
            shadowLengthPoints: 0,
            castTileShadows: true
        )
        XCTAssertEqual(low.dawnHour, SundialThemeBounds.minDawnHour)
        XCTAssertEqual(low.duskHour, SundialThemeBounds.minDuskHour)
        XCTAssertEqual(low.shadowLengthPoints, SundialThemeBounds.minShadowLengthPoints)

        let high = SundialThemePreferencesSnapshot(
            isEnabled: true,
            palette: .meadow,
            dawnHour: 14,
            duskHour: 28,
            shadowLengthPoints: 99,
            castTileShadows: false
        )
        XCTAssertEqual(high.dawnHour, SundialThemeBounds.maxDawnHour)
        XCTAssertEqual(high.duskHour, SundialThemeBounds.maxDuskHour)
        XCTAssertEqual(high.shadowLengthPoints, SundialThemeBounds.maxShadowLengthPoints)
    }

    func testShadowOffsetArcDaylightAndNonFiniteGuards() {
        let snapshot = SundialThemePreferencesSnapshot(
            isEnabled: true,
            palette: .desert,
            dawnHour: 6,
            duskHour: 18,
            shadowLengthPoints: 10,
            castTileShadows: true
        )
        XCTAssertFalse(snapshot.isDaylight(hourOfDay: 5))
        XCTAssertTrue(snapshot.isDaylight(hourOfDay: 12))
        XCTAssertFalse(snapshot.isDaylight(hourOfDay: .nan))
        XCTAssertEqual(snapshot.shadowOffset(hourOfDay: 3), SundialShadowOffset(x: 0, y: 0))

        let dawn = snapshot.shadowOffset(hourOfDay: 6)
        XCTAssertEqual(dawn.x, -10, accuracy: 1e-9)
        XCTAssertEqual(dawn.y, 0, accuracy: 1e-9)

        let noon = snapshot.shadowOffset(hourOfDay: 12)
        XCTAssertEqual(noon.x, 0, accuracy: 1e-9)
        XCTAssertEqual(noon.y, 5, accuracy: 1e-9)

        let dusk = snapshot.shadowOffset(hourOfDay: 18)
        XCTAssertEqual(dusk.x, 10, accuracy: 1e-9)
        XCTAssertEqual(dusk.y, 0, accuracy: 1e-9)

        XCTAssertEqual(snapshot.shadowOffset(hourOfDay: .nan), SundialShadowOffset(x: 0, y: 0))
        XCTAssertEqual(snapshot.shadowOffset(hourOfDay: .infinity), SundialShadowOffset(x: 0, y: 0))
        XCTAssertEqual(snapshot.shadowOffset(hourOfDay: 25), SundialShadowOffset(x: 0, y: 0))
    }

    func testCodableRoundTripAndInvalidRangeRejection() throws {
        let original = SundialThemePreferencesSnapshot(
            isEnabled: true,
            palette: .meadow,
            dawnHour: 7,
            duskHour: 20,
            shadowLengthPoints: 12,
            castTileShadows: false
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SundialThemePreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalid = #"{"isEnabled":true,"palette":"coastal","dawnHour":2,"duskHour":19,"shadowLengthPoints":8,"castTileShadows":true}"#.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(SundialThemePreferencesSnapshot.self, from: invalid))
    }

    func testUserDefaultsStorePersistenceAndCorruptionHandling() throws {
        let suiteName = "SundialThemePreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsSundialThemePreferencesStore(userDefaults: defaults)
        XCTAssertNil(try store.load().get())

        let snapshot = SundialThemePreferencesSnapshot(
            isEnabled: true,
            palette: .desert,
            dawnHour: 5,
            duskHour: 19,
            shadowLengthPoints: 10,
            castTileShadows: true
        )
        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(try store.load().get(), snapshot)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsSundialThemePreferencesStore.defaultStorageKey)
        if case .failure(let error) = store.load() {
            XCTAssertEqual(error, .corruptedData)
        } else {
            XCTFail("Expected corruptedData error")
        }

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertNil(try store.load().get())
    }

    @MainActor
    func testControllerMutationsErrorsAndReset() {
        let store = InMemorySundialThemePreferencesStore()
        let controller = SundialThemePreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setPalette(.meadow))
        XCTAssertEqual(controller.snapshot.palette, .meadow)
        XCTAssertEqual(store.saveCount, 1)

        XCTAssertTrue(controller.setPalette(.meadow))
        XCTAssertEqual(store.saveCount, 1)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setShadowLengthPoints(14))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.shadowLengthPoints, SundialThemeBounds.defaultShadowLengthPoints)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(store.clearCount, 1)
    }
}
