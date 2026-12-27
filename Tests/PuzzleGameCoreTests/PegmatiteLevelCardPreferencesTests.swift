import XCTest
@testable import PuzzleGameCore

final class PegmatiteLevelCardPreferencesTests: XCTestCase {
    func testDefaultValuesAndClamping() {
        let snapshot = PegmatiteLevelCardPreferencesSnapshot.default
        XCTAssertEqual(snapshot.cardDensity, .comfortable)
        XCTAssertEqual(snapshot.cornerRadiusPoints, 12.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.starIndicatorScale, 1.0, accuracy: 0.0001)
        XCTAssertTrue(snapshot.showBestTimeEnabled)

        let clampedLow = PegmatiteLevelCardPreferencesSnapshot(
            cardDensity: .compact,
            cornerRadiusPoints: -0.0,
            starIndicatorScale: 0.0,
            showBestTimeEnabled: false
        )
        XCTAssertEqual(clampedLow.cornerRadiusPoints, 4.0, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.starIndicatorScale, 0.75, accuracy: 0.0001)

        let nonFinite = PegmatiteLevelCardPreferencesSnapshot(
            cardDensity: .spacious,
            cornerRadiusPoints: .nan,
            starIndicatorScale: .infinity,
            showBestTimeEnabled: true
        )
        XCTAssertEqual(nonFinite.cornerRadiusPoints, 12.0, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.starIndicatorScale, 1.0, accuracy: 0.0001)

        let negInfinity = PegmatiteLevelCardPreferencesSnapshot(
            cardDensity: .comfortable,
            cornerRadiusPoints: -.infinity,
            starIndicatorScale: -.infinity,
            showBestTimeEnabled: true
        )
        XCTAssertEqual(negInfinity.cornerRadiusPoints, 12.0, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.starIndicatorScale, 1.0, accuracy: 0.0001)
    }

    func testEffectiveMetricsGuards() {
        let spacious = PegmatiteLevelCardPreferencesSnapshot(
            cardDensity: .spacious,
            cornerRadiusPoints: 16.0,
            starIndicatorScale: 1.25,
            showBestTimeEnabled: true
        )
        XCTAssertEqual(spacious.effectiveCardHeightPoints(baseHeightPoints: 100.0), 120.0, accuracy: 0.0001)
        XCTAssertEqual(spacious.effectiveCardHeightPoints(baseHeightPoints: -0.0), 0.0, accuracy: 0.0001)
        XCTAssertEqual(spacious.effectiveCardHeightPoints(baseHeightPoints: -0.0).sign, .plus)
        XCTAssertEqual(spacious.effectiveCardHeightPoints(baseHeightPoints: .infinity), 0.0, accuracy: 0.0001)
        XCTAssertEqual(spacious.effectiveCardHeightPoints(baseHeightPoints: .nan), 0.0, accuracy: 0.0001)

        XCTAssertEqual(spacious.effectiveStarDiameterPoints(baseDiameterPoints: 16.0), 20.0, accuracy: 0.0001)
        XCTAssertEqual(spacious.effectiveStarDiameterPoints(baseDiameterPoints: -0.0), 0.0, accuracy: 0.0001)
        XCTAssertEqual(spacious.effectiveStarDiameterPoints(baseDiameterPoints: -0.0).sign, .plus)
        XCTAssertEqual(spacious.effectiveStarDiameterPoints(baseDiameterPoints: -.infinity), 0.0, accuracy: 0.0001)
        XCTAssertEqual(spacious.effectiveStarDiameterPoints(baseDiameterPoints: .nan), 0.0, accuracy: 0.0001)
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = PegmatiteLevelCardPreferencesSnapshot(
            cardDensity: .spacious,
            cornerRadiusPoints: 18.0,
            starIndicatorScale: 1.2,
            showBestTimeEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(PegmatiteLevelCardPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidRadius = Data(#"{"cardDensity":"comfortable","cornerRadiusPoints":40.0,"starIndicatorScale":1.0,"showBestTimeEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(PegmatiteLevelCardPreferencesSnapshot.self, from: invalidRadius))

        let invalidScale = Data(#"{"cardDensity":"comfortable","cornerRadiusPoints":12.0,"starIndicatorScale":2.0,"showBestTimeEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(PegmatiteLevelCardPreferencesSnapshot.self, from: invalidScale))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "PegmatiteLevelCardPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsPegmatiteLevelCardPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = PegmatiteLevelCardPreferencesSnapshot(
            cardDensity: .compact,
            cornerRadiusPoints: 8.0,
            starIndicatorScale: 0.9,
            showBestTimeEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsPegmatiteLevelCardPreferencesStore.defaultStorageKey)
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
        let store = InMemoryPegmatiteLevelCardPreferencesStore()
        let controller = PegmatiteLevelCardPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setCardDensity(.spacious)
        controller.setCornerRadiusPoints(20.0)
        controller.setStarIndicatorScale(1.3)
        controller.setShowBestTimeEnabled(false)
        XCTAssertEqual(controller.snapshot.cardDensity, .spacious)
        XCTAssertEqual(controller.snapshot.cornerRadiusPoints, 20.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.starIndicatorScale, 1.3, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.showBestTimeEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setCardDensity(.compact)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.cardDensity, .spacious)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
