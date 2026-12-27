import XCTest
@testable import PuzzleGameCore

final class SpawnIndicatorPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemorySpawnIndicatorPreferencesStore()
        let controller = SpawnIndicatorPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertTrue(controller.snapshot.isEnabled)
        XCTAssertEqual(controller.snapshot.style, .popBadge)
        XCTAssertEqual(controller.snapshot.highlightDurationMilliseconds, 450)
        XCTAssertTrue(controller.snapshot.distinguishFourTile)
        XCTAssertFalse(controller.snapshot.dimUntilSettled)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setStyle(.popBadge))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setHighlightDurationMilliseconds(3000))
        XCTAssertEqual(
            controller.snapshot.highlightDurationMilliseconds,
            SpawnIndicatorBounds.maxHighlightDurationMilliseconds
        )
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setHighlightDurationMilliseconds(10))
        XCTAssertEqual(
            controller.snapshot.highlightDurationMilliseconds,
            SpawnIndicatorBounds.minHighlightDurationMilliseconds
        )
    }

    func testEffectiveDurationAndAccentStyle() {
        let active = SpawnIndicatorPreferencesSnapshot(
            isEnabled: true,
            style: .pulseRing,
            highlightDurationMilliseconds: 400,
            distinguishFourTile: true
        )
        XCTAssertEqual(active.effectiveHighlightDurationMilliseconds(forTileValue: 2), 400)
        XCTAssertEqual(active.effectiveHighlightDurationMilliseconds(forTileValue: 4), 500)
        XCTAssertEqual(active.effectiveHighlightDurationMilliseconds(forTileValue: 0), 0)
        XCTAssertFalse(active.shouldUseAccentStyle(forTileValue: 2))
        XCTAssertTrue(active.shouldUseAccentStyle(forTileValue: 4))

        let noStyle = SpawnIndicatorPreferencesSnapshot(isEnabled: true, style: .none, highlightDurationMilliseconds: 400)
        XCTAssertEqual(noStyle.effectiveHighlightDurationMilliseconds(forTileValue: 4), 0)
        XCTAssertFalse(noStyle.shouldUseAccentStyle(forTileValue: 4))

        let disabled = SpawnIndicatorPreferencesSnapshot(isEnabled: false, style: .popBadge, highlightDurationMilliseconds: 400)
        XCTAssertEqual(disabled.effectiveHighlightDurationMilliseconds(forTileValue: 2), 0)
        XCTAssertFalse(disabled.shouldUseAccentStyle(forTileValue: 4))
    }

    func testUserDefaultsRoundTripAndCorruptedDurationDecoding() throws {
        let suiteName = "SpawnIndicatorPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "spawnIndicator.test"
        let store = UserDefaultsSpawnIndicatorPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = SpawnIndicatorPreferencesSnapshot(
            isEnabled: true,
            style: .subtleOutline,
            highlightDurationMilliseconds: 600,
            distinguishFourTile: false,
            dimUntilSettled: true
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"isEnabled":true,"style":"popBadge","highlightDurationMilliseconds":2000,"distinguishFourTile":true,"dimUntilSettled":false}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case SpawnIndicatorPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemorySpawnIndicatorPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = SpawnIndicatorPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setDimUntilSettled(true))
        XCTAssertFalse(controller.snapshot.dimUntilSettled)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
