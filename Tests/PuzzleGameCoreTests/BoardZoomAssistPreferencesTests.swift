import XCTest
@testable import PuzzleGameCore

final class BoardZoomAssistPreferencesTests: XCTestCase {
    func testSnapshotClampingAndFiniteZoomFactor() {
        let clamped = BoardZoomAssistPreferencesSnapshot(
            isEnabled: true,
            trigger: .autoFocusHighTile,
            zoomPercent: 300,
            autoResetSeconds: 0,
            centerOnActiveTile: false
        )
        XCTAssertEqual(clamped.zoomPercent, BoardZoomAssistBounds.maxZoomPercent)
        XCTAssertEqual(clamped.autoResetSeconds, BoardZoomAssistBounds.minAutoResetSeconds)
        XCTAssertEqual(clamped.maxZoomFactor(), 1.6, accuracy: 0.0001)
        XCTAssertEqual(clamped.resolvedZoomFactor(requestedScale: .nan), 1.0)
        XCTAssertEqual(clamped.resolvedZoomFactor(requestedScale: .infinity), 1.0)
        XCTAssertEqual(clamped.resolvedZoomFactor(requestedScale: 0.5), 1.0)
        XCTAssertEqual(clamped.resolvedZoomFactor(requestedScale: 1.3), 1.3, accuracy: 0.0001)
        XCTAssertEqual(clamped.resolvedZoomFactor(requestedScale: 2.5), 1.6, accuracy: 0.0001)

        let disabled = BoardZoomAssistPreferencesSnapshot(isEnabled: false, zoomPercent: 140)
        XCTAssertEqual(disabled.maxZoomFactor(), 1.0)
        XCTAssertEqual(disabled.resolvedZoomFactor(requestedScale: 1.3), 1.0)
    }

    func testCodableRoundTripAndValidationErrors() throws {
        let snapshot = BoardZoomAssistPreferencesSnapshot(
            isEnabled: true,
            trigger: .pinch,
            zoomPercent: 135,
            autoResetSeconds: 6,
            centerOnActiveTile: false
        )
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(BoardZoomAssistPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, snapshot)

        let invalidZoom = """
        {"isEnabled":true,"trigger":"doubleTap","zoomPercent":90,"autoResetSeconds":4,"centerOnActiveTile":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(BoardZoomAssistPreferencesSnapshot.self, from: invalidZoom))

        let invalidReset = """
        {"isEnabled":true,"trigger":"doubleTap","zoomPercent":125,"autoResetSeconds":20,"centerOnActiveTile":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(BoardZoomAssistPreferencesSnapshot.self, from: invalidReset))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "BoardZoomAssistPreferencesTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsBoardZoomAssistPreferencesStore(userDefaults: defaults, storageKey: "test.zoomAssist")
        XCTAssertEqual(store.load(), .success(nil))

        let custom = BoardZoomAssistPreferencesSnapshot(
            isEnabled: true,
            trigger: .autoFocusHighTile,
            zoomPercent: 145,
            autoResetSeconds: 5,
            centerOnActiveTile: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(store.load(), .success(custom))

        defaults.set(Data("corrupt".utf8), forKey: "test.zoomAssist")
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testControllerNoOpRecoveryAndReset() {
        let store = InMemoryBoardZoomAssistPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = BoardZoomAssistPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setTrigger(.doubleTap))
        XCTAssertEqual(store.saveCount, 0)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setTrigger(.pinch))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.trigger, .doubleTap)

        XCTAssertTrue(controller.setZoomPercent(150))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.zoomPercent, 150)
        XCTAssertEqual(store.saveCount, 1)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
