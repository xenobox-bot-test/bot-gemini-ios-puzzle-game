import XCTest
@testable import PuzzleGameCore

final class ScoreShareCardPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsAndNoOpSaveGuard() {
        let store = InMemoryScoreShareCardPreferencesStore()
        let controller = ScoreShareCardPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.theme, .minimal)
        XCTAssertTrue(controller.snapshot.includeBoardSnapshot)
        XCTAssertTrue(controller.snapshot.includeMoveCountAndDuration)
        XCTAssertTrue(controller.snapshot.includePersonalBestBadge)
        XCTAssertTrue(controller.snapshot.includeWatermark)
        XCTAssertFalse(controller.snapshot.anonymizePlayerName)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setTheme(.minimal))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setTheme(.dark))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setTheme(.dark))
        XCTAssertEqual(store.saveCallCount, 1)
    }

    func testVisibleFieldsAndPlayerNameMasking() {
        let standard = ScoreShareCardPreferencesSnapshot.default
        XCTAssertEqual(
            standard.visibleFields(isPersonalBest: false),
            [.boardSnapshot, .moveCount, .duration, .watermark]
        )
        XCTAssertEqual(
            standard.visibleFields(isPersonalBest: true),
            [.boardSnapshot, .moveCount, .duration, .personalBestBadge, .watermark]
        )
        XCTAssertEqual(standard.displayPlayerName(for: "  Minji  "), "Minji")
        XCTAssertEqual(standard.displayPlayerName(for: "   "), "Player")

        let anonymous = ScoreShareCardPreferencesSnapshot(
            theme: .highContrast,
            includeBoardSnapshot: false,
            includeMoveCountAndDuration: false,
            includePersonalBestBadge: false,
            includeWatermark: false,
            anonymizePlayerName: true
        )
        XCTAssertEqual(anonymous.visibleFields(isPersonalBest: true), [])
        XCTAssertEqual(anonymous.displayPlayerName(for: "Minji"), "Player")
    }

    func testUserDefaultsRoundTripAndCorruptedDecoding() throws {
        let suiteName = "ScoreShareCardPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "scoreShareCard.test"
        let store = UserDefaultsScoreShareCardPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = ScoreShareCardPreferencesSnapshot(
            theme: .festive,
            includeBoardSnapshot: true,
            includeMoveCountAndDuration: false,
            includePersonalBestBadge: true,
            includeWatermark: false,
            anonymizePlayerName: true
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        defaults.set(Data("invalid".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            guard case ScoreShareCardPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryScoreShareCardPreferencesStore()
        store.forcedLoadError = .corruptedData("bad payload")
        let controller = ScoreShareCardPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("bad payload"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setIncludeWatermark(false))
        XCTAssertTrue(controller.snapshot.includeWatermark)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
