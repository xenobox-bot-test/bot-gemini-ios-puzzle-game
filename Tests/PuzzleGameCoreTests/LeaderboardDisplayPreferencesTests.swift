import XCTest
@testable import PuzzleGameCore

final class LeaderboardDisplayPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryLeaderboardDisplayPreferencesStore()
        let controller = LeaderboardDisplayPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.defaultScope, .friends)
        XCTAssertEqual(controller.snapshot.defaultPeriod, .weekly)
        XCTAssertTrue(controller.snapshot.highlightOwnRank)
        XCTAssertFalse(controller.snapshot.showAnonymousInitials)
        XCTAssertEqual(controller.snapshot.rowsPerPage, 20)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setDefaultScope(.friends))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setRowsPerPage(2))
        XCTAssertEqual(controller.snapshot.rowsPerPage, LeaderboardDisplayBounds.minRowsPerPage)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setRowsPerPage(100))
        XCTAssertEqual(controller.snapshot.rowsPerPage, LeaderboardDisplayBounds.maxRowsPerPage)
    }

    func testVisibleRowsAndNameFormatting() {
        let standard = LeaderboardDisplayPreferencesSnapshot.default
        XCTAssertEqual(standard.effectiveVisibleRows(totalEntries: 0), 0)
        XCTAssertEqual(standard.effectiveVisibleRows(totalEntries: -3), 0)
        XCTAssertEqual(standard.effectiveVisibleRows(totalEntries: 12), 12)
        XCTAssertEqual(standard.effectiveVisibleRows(totalEntries: 50), 20)
        XCTAssertEqual(standard.formattedDisplayName(for: "Minji Kim"), "Minji Kim")
        XCTAssertEqual(standard.formattedDisplayName(for: "   "), "Player")

        let anon = LeaderboardDisplayPreferencesSnapshot(
            defaultScope: .global,
            defaultPeriod: .allTime,
            highlightOwnRank: false,
            showAnonymousInitials: true,
            rowsPerPage: 10
        )
        XCTAssertEqual(anon.formattedDisplayName(for: "Minji Kim"), "M.K.")
        XCTAssertEqual(anon.formattedDisplayName(for: "Alex"), "A.")
    }

    func testUserDefaultsRoundTripAndCorruptedRowsDecoding() throws {
        let suiteName = "LeaderboardDisplayPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "leaderboardDisplay.test"
        let store = UserDefaultsLeaderboardDisplayPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = LeaderboardDisplayPreferencesSnapshot(
            defaultScope: .regional,
            defaultPeriod: .daily,
            highlightOwnRank: false,
            showAnonymousInitials: true,
            rowsPerPage: 30
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"defaultScope":"global","defaultPeriod":"weekly","highlightOwnRank":true,"showAnonymousInitials":false,"rowsPerPage":99}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case LeaderboardDisplayPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryLeaderboardDisplayPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = LeaderboardDisplayPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setDefaultPeriod(.allTime))
        XCTAssertEqual(controller.snapshot.defaultPeriod, .weekly)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
