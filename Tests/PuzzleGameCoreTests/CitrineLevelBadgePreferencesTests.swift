import XCTest
@testable import PuzzleGameCore

final class CitrineLevelBadgePreferencesTests: XCTestCase {
    func testDefaultValuesClampingAndNegativeZero() {
        let snapshot = CitrineLevelBadgePreferencesSnapshot.default
        XCTAssertEqual(snapshot.badgeShape, .medallion)
        XCTAssertEqual(snapshot.badgeSize, 40.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.accentOpacity, 0.85, accuracy: 0.0001)
        XCTAssertTrue(snapshot.showCrownOnPerfectEnabled)

        let clampedLow = CitrineLevelBadgePreferencesSnapshot(
            badgeShape: .crest,
            badgeSize: -0.0,
            accentOpacity: -0.0,
            showCrownOnPerfectEnabled: false
        )
        XCTAssertEqual(clampedLow.badgeSize, 24.0, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.accentOpacity, 0.2, accuracy: 0.0001)

        let nonFinite = CitrineLevelBadgePreferencesSnapshot(
            badgeShape: .ribbon,
            badgeSize: .nan,
            accentOpacity: .infinity,
            showCrownOnPerfectEnabled: true
        )
        XCTAssertEqual(nonFinite.badgeSize, 40.0, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.accentOpacity, 0.85, accuracy: 0.0001)

        let negInfinity = CitrineLevelBadgePreferencesSnapshot(
            badgeShape: .medallion,
            badgeSize: -.infinity,
            accentOpacity: -.infinity,
            showCrownOnPerfectEnabled: true
        )
        XCTAssertEqual(negInfinity.badgeSize, 40.0, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.accentOpacity, 0.85, accuracy: 0.0001)
    }

    func testEffectiveSizeAndCrownGuards() {
        let crest = CitrineLevelBadgePreferencesSnapshot(
            badgeShape: .crest,
            badgeSize: 40.0,
            accentOpacity: 0.9,
            showCrownOnPerfectEnabled: true
        )
        XCTAssertEqual(crest.effectiveBadgeSize(starCount: 0.0), 42.0, accuracy: 0.0001)
        XCTAssertEqual(crest.effectiveBadgeSize(starCount: 3.0), 46.2, accuracy: 0.0001)
        XCTAssertEqual(crest.effectiveBadgeSize(starCount: .infinity), 46.2, accuracy: 0.0001)
        XCTAssertEqual(crest.effectiveBadgeSize(starCount: -.infinity), 42.0, accuracy: 0.0001)
        XCTAssertEqual(crest.effectiveBadgeSize(starCount: .nan), 42.0, accuracy: 0.0001)
        XCTAssertEqual(crest.effectiveBadgeSize(starCount: -0.0), 42.0, accuracy: 0.0001)

        XCTAssertTrue(crest.shouldShowCrown(starCount: 3.0))
        XCTAssertTrue(crest.shouldShowCrown(starCount: .infinity))
        XCTAssertFalse(crest.shouldShowCrown(starCount: 2.0))
        XCTAssertFalse(crest.shouldShowCrown(starCount: -.infinity))
        XCTAssertFalse(crest.shouldShowCrown(starCount: .nan))
        XCTAssertFalse(crest.shouldShowCrown(starCount: -0.0))

        let noCrown = CitrineLevelBadgePreferencesSnapshot(
            badgeShape: .medallion,
            badgeSize: 40.0,
            accentOpacity: 0.8,
            showCrownOnPerfectEnabled: false
        )
        XCTAssertFalse(noCrown.shouldShowCrown(starCount: 3.0))
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = CitrineLevelBadgePreferencesSnapshot(
            badgeShape: .ribbon,
            badgeSize: 48.0,
            accentOpacity: 0.7,
            showCrownOnPerfectEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(CitrineLevelBadgePreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidSize = Data(#"{"badgeShape":"medallion","badgeSize":80.0,"accentOpacity":0.8,"showCrownOnPerfectEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(CitrineLevelBadgePreferencesSnapshot.self, from: invalidSize))

        let invalidOpacity = Data(#"{"badgeShape":"medallion","badgeSize":40.0,"accentOpacity":0.1,"showCrownOnPerfectEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(CitrineLevelBadgePreferencesSnapshot.self, from: invalidOpacity))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "CitrineLevelBadgePreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsCitrineLevelBadgePreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = CitrineLevelBadgePreferencesSnapshot(
            badgeShape: .crest,
            badgeSize: 52.0,
            accentOpacity: 0.95,
            showCrownOnPerfectEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsCitrineLevelBadgePreferencesStore.defaultStorageKey)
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
        let store = InMemoryCitrineLevelBadgePreferencesStore()
        let controller = CitrineLevelBadgePreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setBadgeShape(.crest)
        controller.setBadgeSize(44.0)
        controller.setAccentOpacity(0.6)
        controller.setShowCrownOnPerfectEnabled(false)

        XCTAssertEqual(controller.snapshot.badgeShape, .crest)
        XCTAssertEqual(controller.snapshot.badgeSize, 44.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.accentOpacity, 0.6, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.showCrownOnPerfectEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setBadgeSize(30.0)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.badgeSize, 44.0, accuracy: 0.0001)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
