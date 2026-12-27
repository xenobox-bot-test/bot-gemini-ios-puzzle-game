import XCTest
@testable import PuzzleGameCore

final class PauseBlurPreferencesTests: XCTestCase {
    func testSnapshotClampingAndFiniteInterpolation() {
        let clamped = PauseBlurPreferencesSnapshot(
            isEnabled: true,
            style: .heavy,
            blurRadiusPoints: 100,
            dimOpacityPercent: 1,
            hideBoardImmediately: false
        )
        XCTAssertEqual(clamped.blurRadiusPoints, PauseBlurBounds.maxBlurRadiusPoints)
        XCTAssertEqual(clamped.dimOpacityPercent, PauseBlurBounds.minDimOpacityPercent)
        XCTAssertEqual(clamped.dimOpacity(), 0.1, accuracy: 0.0001)

        XCTAssertEqual(clamped.interpolatedRadius(progress: .nan), 0)
        XCTAssertEqual(clamped.interpolatedRadius(progress: .infinity), 0)
        XCTAssertEqual(clamped.interpolatedRadius(progress: -0.5), 0)
        XCTAssertEqual(clamped.interpolatedRadius(progress: 0.5), 15.0, accuracy: 0.0001)
        XCTAssertEqual(clamped.interpolatedRadius(progress: 2.0), 30.0, accuracy: 0.0001)

        let disabled = PauseBlurPreferencesSnapshot(isEnabled: false, blurRadiusPoints: 20, dimOpacityPercent: 60)
        XCTAssertEqual(disabled.interpolatedRadius(progress: 1.0), 0)
        XCTAssertEqual(disabled.dimOpacity(), 0)
    }

    func testCodableRoundTripAndValidationErrors() throws {
        let snapshot = PauseBlurPreferencesSnapshot(
            isEnabled: true,
            style: .ultraThin,
            blurRadiusPoints: 16,
            dimOpacityPercent: 55,
            hideBoardImmediately: false
        )
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(PauseBlurPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, snapshot)

        let invalidRadius = """
        {"isEnabled":true,"style":"regular","blurRadiusPoints":1,"dimOpacityPercent":45,"hideBoardImmediately":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(PauseBlurPreferencesSnapshot.self, from: invalidRadius))

        let invalidDim = """
        {"isEnabled":true,"style":"regular","blurRadiusPoints":12,"dimOpacityPercent":95,"hideBoardImmediately":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(PauseBlurPreferencesSnapshot.self, from: invalidDim))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "PauseBlurPreferencesTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsPauseBlurPreferencesStore(userDefaults: defaults, storageKey: "test.pauseBlur")
        XCTAssertEqual(store.load(), .success(nil))

        let custom = PauseBlurPreferencesSnapshot(
            isEnabled: true,
            style: .heavy,
            blurRadiusPoints: 24,
            dimOpacityPercent: 70,
            hideBoardImmediately: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(store.load(), .success(custom))

        defaults.set(Data("corrupt".utf8), forKey: "test.pauseBlur")
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testControllerNoOpRecoveryAndReset() {
        let store = InMemoryPauseBlurPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = PauseBlurPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setStyle(.regular))
        XCTAssertEqual(store.saveCount, 0)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setStyle(.heavy))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.style, .regular)

        XCTAssertTrue(controller.setBlurRadiusPoints(20))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.blurRadiusPoints, 20)
        XCTAssertEqual(store.saveCount, 1)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
