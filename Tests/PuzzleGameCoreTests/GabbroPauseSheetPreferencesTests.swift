import XCTest
@testable import PuzzleGameCore

final class GabbroPauseSheetPreferencesTests: XCTestCase {
    func testDefaultValuesAndClamping() {
        let snapshot = GabbroPauseSheetPreferencesSnapshot.default
        XCTAssertEqual(snapshot.backdropStyle, .blurred)
        XCTAssertEqual(snapshot.sheetCornerRadiusPoints, 20.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.dimStrength, 0.55, accuracy: 0.0001)
        XCTAssertTrue(snapshot.showLevelStatsEnabled)

        let clampedLow = GabbroPauseSheetPreferencesSnapshot(
            backdropStyle: .dimmed,
            sheetCornerRadiusPoints: -0.0,
            dimStrength: 0.0,
            showLevelStatsEnabled: false
        )
        XCTAssertEqual(clampedLow.sheetCornerRadiusPoints, 8.0, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.dimStrength, 0.1, accuracy: 0.0001)

        let nonFinite = GabbroPauseSheetPreferencesSnapshot(
            backdropStyle: .solid,
            sheetCornerRadiusPoints: .nan,
            dimStrength: .infinity,
            showLevelStatsEnabled: true
        )
        XCTAssertEqual(nonFinite.sheetCornerRadiusPoints, 20.0, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.dimStrength, 0.55, accuracy: 0.0001)

        let negInfinity = GabbroPauseSheetPreferencesSnapshot(
            backdropStyle: .blurred,
            sheetCornerRadiusPoints: -.infinity,
            dimStrength: -.infinity,
            showLevelStatsEnabled: true
        )
        XCTAssertEqual(negInfinity.sheetCornerRadiusPoints, 20.0, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.dimStrength, 0.55, accuracy: 0.0001)
    }

    func testEffectiveDimAndWidthGuards() {
        let blurred = GabbroPauseSheetPreferencesSnapshot(
            backdropStyle: .blurred,
            sheetCornerRadiusPoints: 16.0,
            dimStrength: 0.4,
            showLevelStatsEnabled: true
        )
        XCTAssertEqual(blurred.effectiveDimOpacity(reduceTransparencyActive: false), 0.65, accuracy: 0.0001)
        XCTAssertEqual(blurred.effectiveDimOpacity(reduceTransparencyActive: true), 0.95, accuracy: 0.0001)

        XCTAssertEqual(blurred.effectiveSheetWidthPoints(viewportWidth: 400.0), 340.0, accuracy: 0.0001)
        XCTAssertEqual(blurred.effectiveSheetWidthPoints(viewportWidth: 100.0), 240.0, accuracy: 0.0001)
        XCTAssertEqual(blurred.effectiveSheetWidthPoints(viewportWidth: 1000.0), 480.0, accuracy: 0.0001)
        XCTAssertEqual(blurred.effectiveSheetWidthPoints(viewportWidth: -0.0), 240.0, accuracy: 0.0001)
        XCTAssertEqual(blurred.effectiveSheetWidthPoints(viewportWidth: -.infinity), 240.0, accuracy: 0.0001)
        XCTAssertEqual(blurred.effectiveSheetWidthPoints(viewportWidth: .infinity), 480.0, accuracy: 0.0001)
        XCTAssertEqual(blurred.effectiveSheetWidthPoints(viewportWidth: .nan), 240.0, accuracy: 0.0001)
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = GabbroPauseSheetPreferencesSnapshot(
            backdropStyle: .solid,
            sheetCornerRadiusPoints: 24.0,
            dimStrength: 0.8,
            showLevelStatsEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(GabbroPauseSheetPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidRadius = Data(#"{"backdropStyle":"blurred","sheetCornerRadiusPoints":48.0,"dimStrength":0.55,"showLevelStatsEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(GabbroPauseSheetPreferencesSnapshot.self, from: invalidRadius))

        let invalidDim = Data(#"{"backdropStyle":"blurred","sheetCornerRadiusPoints":20.0,"dimStrength":1.2,"showLevelStatsEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(GabbroPauseSheetPreferencesSnapshot.self, from: invalidDim))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "GabbroPauseSheetPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsGabbroPauseSheetPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = GabbroPauseSheetPreferencesSnapshot(
            backdropStyle: .dimmed,
            sheetCornerRadiusPoints: 14.0,
            dimStrength: 0.5,
            showLevelStatsEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsGabbroPauseSheetPreferencesStore.defaultStorageKey)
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
        let store = InMemoryGabbroPauseSheetPreferencesStore()
        let controller = GabbroPauseSheetPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setBackdropStyle(.solid)
        controller.setSheetCornerRadiusPoints(28.0)
        controller.setDimStrength(0.85)
        controller.setShowLevelStatsEnabled(false)
        XCTAssertEqual(controller.snapshot.backdropStyle, .solid)
        XCTAssertEqual(controller.snapshot.sheetCornerRadiusPoints, 28.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.dimStrength, 0.85, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.showLevelStatsEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setBackdropStyle(.dimmed)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.backdropStyle, .solid)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
