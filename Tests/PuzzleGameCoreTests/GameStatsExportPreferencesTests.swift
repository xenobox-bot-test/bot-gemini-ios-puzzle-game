import XCTest
@testable import PuzzleGameCore

@MainActor
final class GameStatsExportPreferencesTests: XCTestCase {
    func testFormatDateRangeFilenameAndPersistenceRoundTrip() throws {
        let suiteName = "GameStatsExportPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsGameStatsExportPreferencesStore(userDefaults: defaults)
        let controller = GameStatsExportPreferencesController(store: store)

        XCTAssertTrue(controller.setFormat(.csv))
        XCTAssertTrue(controller.setDateRange(.last7Days))
        XCTAssertTrue(controller.setSection(.achievements, included: false))
        XCTAssertTrue(controller.setPrivacyOptions(anonymizePlayerName: true, includeMoveTimestamps: true))

        XCTAssertEqual(
            controller.suggestedFilename(prefix: "My Stats!", dayKey: "2026-12-27"),
            "mystats-last7Days-2026-12-27.csv"
        )

        let reloaded = GameStatsExportPreferencesController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        XCTAssertNil(reloaded.lastError)
    }

    func testEmptySectionSelectionAndNoOpSaveGuards() {
        let store = InMemoryGameStatsExportPreferencesStore()
        let controller = GameStatsExportPreferencesController(store: store)

        XCTAssertTrue(controller.setFormat(.json))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setSection(.summary, included: false))
        XCTAssertTrue(controller.setSection(.dailyStreak, included: false))
        XCTAssertTrue(controller.setSection(.highScores, included: false))
        XCTAssertEqual(store.saveCallCount, 3)

        XCTAssertFalse(controller.setSection(.achievements, included: false))
        XCTAssertEqual(controller.lastError, .emptySectionSelection)
        XCTAssertEqual(controller.snapshot.includedSections, [.achievements])
        XCTAssertEqual(store.saveCallCount, 3)

        XCTAssertTrue(controller.setSection(.achievements, included: true))
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(store.saveCallCount, 3)
    }

    func testCorruptedDataBlocksMutationsUntilReset() throws {
        let suiteName = "GameStatsExportCorruptedTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle.gameStatsExportPreferences.v1"
        defaults.set(Data("broken".utf8), forKey: key)

        let store = UserDefaultsGameStatsExportPreferencesStore(userDefaults: defaults, key: key)
        let controller = GameStatsExportPreferencesController(store: store)

        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setFormat(.markdown))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setDateRange(.allTime))
        XCTAssertEqual(controller.lastError, .corruptedData)

        XCTAssertTrue(controller.reset())
        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.setFormat(.markdown))
        XCTAssertEqual(controller.snapshot.format, .markdown)
    }

    func testUserDefaultsRejectsEmptyIncludedSectionsAsCorrupted() throws {
        let suiteName = "GameStatsExportEmptySectionsTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle.gameStatsExportPreferences.v1"
        let invalidSnapshot = GameStatsExportPreferencesSnapshot(
            format: .json,
            dateRange: .allTime,
            includedSections: []
        )
        defaults.set(try JSONEncoder().encode(invalidSnapshot), forKey: key)

        let store = UserDefaultsGameStatsExportPreferencesStore(userDefaults: defaults, key: key)
        let controller = GameStatsExportPreferencesController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
    }
}
