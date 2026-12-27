import XCTest
@testable import PuzzleGameCore

final class DioriteHintBadgePreferencesTests: XCTestCase {
    func testBoundsClampAndNormalizeNegativeZero() {
        XCTAssertEqual(
            DioriteHintBadgeBounds.clampBadgeScale(0.2),
            DioriteHintBadgeBounds.minBadgeScale
        )
        XCTAssertEqual(
            DioriteHintBadgeBounds.clampBadgeScale(3.0),
            DioriteHintBadgeBounds.maxBadgeScale
        )
        XCTAssertEqual(
            DioriteHintBadgeBounds.clampBadgeScale(.nan),
            DioriteHintBadgeBounds.defaultBadgeScale
        )
        XCTAssertEqual(
            DioriteHintBadgeBounds.clampBadgeScale(.infinity),
            DioriteHintBadgeBounds.defaultBadgeScale
        )

        XCTAssertEqual(DioriteHintBadgeBounds.clampPulseOpacity(-0.3), 0.0)
        XCTAssertEqual(DioriteHintBadgeBounds.clampPulseOpacity(1.7), 1.0)
        XCTAssertEqual(
            DioriteHintBadgeBounds.clampPulseOpacity(.nan),
            DioriteHintBadgeBounds.defaultPulseOpacity
        )
        XCTAssertFalse(DioriteHintBadgeBounds.clampPulseOpacity(-0.0).sign == .minus)
    }

    func testEffectiveDiameterAndBadgeText() {
        let snapshot = DioriteHintBadgePreferencesSnapshot(
            badgePlacement: .bottomTrailing,
            badgeScale: 1.25,
            pulseOpacity: 0.7,
            showCountEnabled: true
        )
        XCTAssertEqual(snapshot.effectiveDiameterPoints(baseDiameter: 20.0), 25.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.effectiveDiameterPoints(baseDiameter: -5.0), 0.0)
        XCTAssertEqual(snapshot.effectiveDiameterPoints(baseDiameter: .nan), 0.0)
        XCTAssertEqual(snapshot.effectiveDiameterPoints(baseDiameter: .infinity), 0.0)

        XCTAssertNil(snapshot.formattedBadgeText(remainingHints: 0))
        XCTAssertNil(snapshot.formattedBadgeText(remainingHints: -3))
        XCTAssertEqual(snapshot.formattedBadgeText(remainingHints: 5), "5")
        XCTAssertEqual(snapshot.formattedBadgeText(remainingHints: 99), "99")
        XCTAssertEqual(snapshot.formattedBadgeText(remainingHints: 150), "99+")

        let dotOnly = DioriteHintBadgePreferencesSnapshot(showCountEnabled: false)
        XCTAssertEqual(dotOnly.formattedBadgeText(remainingHints: 4), "")
        XCTAssertNil(dotOnly.formattedBadgeText(remainingHints: 0))
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = DioriteHintBadgePreferencesSnapshot(
            badgePlacement: .centered,
            badgeScale: 1.35,
            pulseOpacity: 0.65,
            showCountEnabled: false
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(DioriteHintBadgePreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidScale = Data(
            #"{"badgePlacement":"topTrailing","badgeScale":2.2,"pulseOpacity":0.8,"showCountEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(DioriteHintBadgePreferencesSnapshot.self, from: invalidScale)
        )

        let invalidOpacity = Data(
            #"{"badgePlacement":"topTrailing","badgeScale":1.0,"pulseOpacity":-0.1,"showCountEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(DioriteHintBadgePreferencesSnapshot.self, from: invalidOpacity)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "DioriteHintBadgeTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsDioriteHintBadgePreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = DioriteHintBadgePreferencesSnapshot(
            badgePlacement: .bottomTrailing,
            badgeScale: 1.2,
            pulseOpacity: 0.55,
            showCountEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsDioriteHintBadgePreferencesStore.defaultStorageKey)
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
        let store = InMemoryDioriteHintBadgePreferencesStore()
        let controller = DioriteHintBadgePreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setBadgePlacement(.centered)
        controller.setBadgeScale(1.4)
        controller.setPulseOpacity(0.9)
        controller.setShowCountEnabled(false)
        XCTAssertEqual(controller.snapshot.badgePlacement, .centered)
        XCTAssertEqual(controller.snapshot.badgeScale, 1.4, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.pulseOpacity, 0.9, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.showCountEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setBadgePlacement(.bottomTrailing)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.badgePlacement, .centered)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
