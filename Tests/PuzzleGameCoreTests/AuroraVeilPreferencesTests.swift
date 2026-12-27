import XCTest
@testable import PuzzleGameCore

final class AuroraVeilPreferencesTests: XCTestCase {
    func testSnapshotClampsOutOfRangeValues() {
        let low = AuroraVeilPreferencesSnapshot(
            isEnabled: true,
            theme: .boreal,
            opacityPercent: 0,
            wavePeriodSeconds: 1,
            pauseWhenIdle: true
        )
        XCTAssertEqual(low.opacityPercent, AuroraVeilBounds.minOpacityPercent)
        XCTAssertEqual(low.wavePeriodSeconds, AuroraVeilBounds.minWavePeriodSeconds)

        let high = AuroraVeilPreferencesSnapshot(
            isEnabled: true,
            theme: .mist,
            opacityPercent: 99,
            wavePeriodSeconds: 500,
            pauseWhenIdle: false
        )
        XCTAssertEqual(high.opacityPercent, AuroraVeilBounds.maxOpacityPercent)
        XCTAssertEqual(high.wavePeriodSeconds, AuroraVeilBounds.maxWavePeriodSeconds)
    }

    func testLayerOpacityWaveIdleAndNonFiniteGuards() {
        let snapshot = AuroraVeilPreferencesSnapshot(
            isEnabled: true,
            theme: .solstice,
            opacityPercent: 40,
            wavePeriodSeconds: 20,
            pauseWhenIdle: true
        )
        XCTAssertEqual(snapshot.layerOpacity(elapsedSeconds: 5, isIdle: true), 0)
        XCTAssertEqual(snapshot.layerOpacity(elapsedSeconds: 0, isIdle: false), 0.2, accuracy: 1e-9)
        XCTAssertEqual(snapshot.layerOpacity(elapsedSeconds: 5, isIdle: false), 0.4, accuracy: 1e-9)
        XCTAssertEqual(snapshot.layerOpacity(elapsedSeconds: 15, isIdle: false), 0, accuracy: 1e-9)
        XCTAssertEqual(snapshot.layerOpacity(elapsedSeconds: .nan, isIdle: false), 0)
        XCTAssertEqual(snapshot.layerOpacity(elapsedSeconds: .infinity, isIdle: false), 0)
        XCTAssertEqual(snapshot.layerOpacity(elapsedSeconds: -2, isIdle: false), 0)
    }

    func testCodableRoundTripAndInvalidRangeRejection() throws {
        let original = AuroraVeilPreferencesSnapshot(
            isEnabled: true,
            theme: .mist,
            opacityPercent: 30,
            wavePeriodSeconds: 32,
            pauseWhenIdle: false
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(AuroraVeilPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalid = #"{"isEnabled":true,"theme":"boreal","opacityPercent":2,"wavePeriodSeconds":24,"pauseWhenIdle":true}"#.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(AuroraVeilPreferencesSnapshot.self, from: invalid))
    }

    func testUserDefaultsStorePersistenceAndCorruptionHandling() throws {
        let suiteName = "AuroraVeilPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsAuroraVeilPreferencesStore(userDefaults: defaults)
        XCTAssertNil(try store.load().get())

        let snapshot = AuroraVeilPreferencesSnapshot(
            isEnabled: true,
            theme: .solstice,
            opacityPercent: 25,
            wavePeriodSeconds: 16,
            pauseWhenIdle: true
        )
        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(try store.load().get(), snapshot)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsAuroraVeilPreferencesStore.defaultStorageKey)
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
        let store = InMemoryAuroraVeilPreferencesStore()
        let controller = AuroraVeilPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setTheme(.mist))
        XCTAssertEqual(controller.snapshot.theme, .mist)
        XCTAssertEqual(store.saveCount, 1)

        XCTAssertTrue(controller.setTheme(.mist))
        XCTAssertEqual(store.saveCount, 1)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setOpacityPercent(35))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.opacityPercent, AuroraVeilBounds.defaultOpacityPercent)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(store.clearCount, 1)
    }
}
