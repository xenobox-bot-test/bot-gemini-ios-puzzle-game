import XCTest
@testable import PuzzleGameCore

final class LanguageLocalizationPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsAndNoOpSaveGuard() {
        let store = InMemoryLanguageLocalizationPreferencesStore()
        let controller = LanguageLocalizationPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.language, .system)
        XCTAssertEqual(controller.snapshot.numberFormat, .grouped)
        XCTAssertFalse(controller.snapshot.useLocalizedDigits)
        XCTAssertEqual(controller.snapshot.dateStyle, .relative)
        XCTAssertNil(controller.error)
        XCTAssertFalse(controller.isCorrupted)

        XCTAssertTrue(controller.setLanguage(.system))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setLanguage(.korean))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertEqual(controller.snapshot.language, .korean)
        XCTAssertEqual(controller.snapshot.effectiveLocaleIdentifier(systemLocaleIdentifier: "en_US"), "ko")

        XCTAssertTrue(controller.setLanguage(.korean))
        XCTAssertEqual(store.saveCallCount, 1)
    }

    func testFormatScoreAcrossStylesAndBounds() {
        let grouped = LanguageLocalizationPreferencesSnapshot(numberFormat: .grouped)
        XCTAssertEqual(grouped.formatScore(0), "0")
        XCTAssertEqual(grouped.formatScore(-42), "0")
        XCTAssertEqual(grouped.formatScore(1234567), "1,234,567")

        let plain = LanguageLocalizationPreferencesSnapshot(numberFormat: .plain)
        XCTAssertEqual(plain.formatScore(1234567), "1234567")

        let compact = LanguageLocalizationPreferencesSnapshot(numberFormat: .compact)
        XCTAssertEqual(compact.formatScore(950), "950")
        XCTAssertEqual(compact.formatScore(1250), "1.2K")
        XCTAssertEqual(compact.formatScore(2500000), "2.5M")
    }

    @MainActor
    func testUserDefaultsRoundTripAndCorruptionRecovery() {
        let suiteName = "LanguageLocalizationPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.language_localization_preferences"
        let store = UserDefaultsLanguageLocalizationPreferencesStore(userDefaults: defaults, key: key)
        let controller = LanguageLocalizationPreferencesController(store: store)

        XCTAssertTrue(controller.setLanguage(.japanese))
        XCTAssertTrue(controller.setNumberFormat(.compact))
        XCTAssertTrue(controller.setUseLocalizedDigits(true))
        XCTAssertTrue(controller.setDateStyle(.shortNumeric))

        let reloaded = LanguageLocalizationPreferencesController(store: store)
        XCTAssertEqual(reloaded.snapshot.language, .japanese)
        XCTAssertEqual(reloaded.snapshot.numberFormat, .compact)
        XCTAssertTrue(reloaded.snapshot.useLocalizedDigits)
        XCTAssertEqual(reloaded.snapshot.dateStyle, .shortNumeric)

        defaults.set(Data("not-json".utf8), forKey: key)
        let corrupted = LanguageLocalizationPreferencesController(store: store)
        XCTAssertTrue(corrupted.isCorrupted)
        XCTAssertEqual(corrupted.error, .corruptedData)
        XCTAssertFalse(corrupted.setLanguage(.french))
        XCTAssertEqual(corrupted.snapshot, .default)

        XCTAssertTrue(corrupted.reset())
        XCTAssertFalse(corrupted.isCorrupted)
        XCTAssertNil(corrupted.error)
        XCTAssertTrue(corrupted.setLanguage(.spanish))
        XCTAssertEqual(corrupted.snapshot.language, .spanish)
    }

    @MainActor
    func testPersistenceFailurePreservesPreviousState() {
        let store = InMemoryLanguageLocalizationPreferencesStore()
        let controller = LanguageLocalizationPreferencesController(store: store)
        XCTAssertTrue(controller.setLanguage(.german))

        store.saveError = .persistenceFailure("disk full")
        XCTAssertFalse(controller.setNumberFormat(.plain))
        XCTAssertEqual(controller.snapshot.language, .german)
        XCTAssertEqual(controller.snapshot.numberFormat, .grouped)
        XCTAssertEqual(controller.error, .persistenceFailure("disk full"))

        store.saveError = nil
        XCTAssertTrue(controller.setNumberFormat(.plain))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.numberFormat, .plain)
    }
}
