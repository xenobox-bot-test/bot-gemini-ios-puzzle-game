import XCTest
@testable import PuzzleGameCore

final class PocketGuardPreferencesTests: XCTestCase {
    func testSnapshotClampsOutOfRangeValues() {
        let low = PocketGuardPreferencesSnapshot(
            isEnabled: true,
            trigger: .idleOnly,
            idleLockSeconds: 1,
            unlockHoldMs: 50,
            dimOverlayEnabled: false
        )
        XCTAssertEqual(low.idleLockSeconds, PocketGuardBounds.minIdleLockSeconds)
        XCTAssertEqual(low.unlockHoldMs, PocketGuardBounds.minUnlockHoldMs)

        let high = PocketGuardPreferencesSnapshot(
            isEnabled: true,
            trigger: .idleOrFaceDown,
            idleLockSeconds: 999,
            unlockHoldMs: 5000,
            dimOverlayEnabled: true
        )
        XCTAssertEqual(high.idleLockSeconds, PocketGuardBounds.maxIdleLockSeconds)
        XCTAssertEqual(high.unlockHoldMs, PocketGuardBounds.maxUnlockHoldMs)
    }

    func testShouldEngageLockRespectsTriggerAndNonFiniteIdle() {
        let idleOrFace = PocketGuardPreferencesSnapshot(
            isEnabled: true,
            trigger: .idleOrFaceDown,
            idleLockSeconds: 20,
            unlockHoldMs: 800,
            dimOverlayEnabled: true
        )
        XCTAssertFalse(idleOrFace.shouldEngageLock(idleSeconds: 10, isFaceDown: false))
        XCTAssertTrue(idleOrFace.shouldEngageLock(idleSeconds: 20, isFaceDown: false))
        XCTAssertTrue(idleOrFace.shouldEngageLock(idleSeconds: 0, isFaceDown: true))
        XCTAssertFalse(idleOrFace.shouldEngageLock(idleSeconds: .nan, isFaceDown: false))
        XCTAssertFalse(idleOrFace.shouldEngageLock(idleSeconds: .infinity, isFaceDown: false))
        XCTAssertFalse(idleOrFace.shouldEngageLock(idleSeconds: -5, isFaceDown: false))

        let faceOnly = PocketGuardPreferencesSnapshot(isEnabled: true, trigger: .faceDownOnly)
        XCTAssertFalse(faceOnly.shouldEngageLock(idleSeconds: 120, isFaceDown: false))
        XCTAssertTrue(faceOnly.shouldEngageLock(idleSeconds: 0, isFaceDown: true))

        let idleOnly = PocketGuardPreferencesSnapshot(isEnabled: true, trigger: .idleOnly, idleLockSeconds: 15)
        XCTAssertFalse(idleOnly.shouldEngageLock(idleSeconds: 10, isFaceDown: true))
        XCTAssertTrue(idleOnly.shouldEngageLock(idleSeconds: 15, isFaceDown: false))

        let disabled = PocketGuardPreferencesSnapshot(isEnabled: false, trigger: .idleOrFaceDown)
        XCTAssertFalse(disabled.shouldEngageLock(idleSeconds: 120, isFaceDown: true))
    }

    func testUnlockProgressGuardsBoundsAndNonFinite() {
        let snapshot = PocketGuardPreferencesSnapshot(isEnabled: true, unlockHoldMs: 800)
        XCTAssertEqual(snapshot.unlockProgress(heldMs: 0), 0)
        XCTAssertEqual(snapshot.unlockProgress(heldMs: -100), 0)
        XCTAssertEqual(snapshot.unlockProgress(heldMs: 400), 0.5, accuracy: 1e-9)
        XCTAssertEqual(snapshot.unlockProgress(heldMs: 1200), 1.0)
        XCTAssertEqual(snapshot.unlockProgress(heldMs: .nan), 0)
        XCTAssertEqual(snapshot.unlockProgress(heldMs: .infinity), 0)
        XCTAssertEqual(snapshot.unlockProgress(heldMs: .greatestFiniteMagnitude), 1.0)

        let disabled = PocketGuardPreferencesSnapshot(isEnabled: false, unlockHoldMs: 800)
        XCTAssertEqual(disabled.unlockProgress(heldMs: 800), 0)
    }

    func testCodableRoundTripAndInvalidRangeRejection() throws {
        let original = PocketGuardPreferencesSnapshot(
            isEnabled: true,
            trigger: .idleOnly,
            idleLockSeconds: 45,
            unlockHoldMs: 1200,
            dimOverlayEnabled: false
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(PocketGuardPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let badIdle = #"{"isEnabled":true,"trigger":"idleOnly","idleLockSeconds":2,"unlockHoldMs":800,"dimOverlayEnabled":true}"#.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(PocketGuardPreferencesSnapshot.self, from: badIdle))

        let badHold = #"{"isEnabled":true,"trigger":"idleOnly","idleLockSeconds":20,"unlockHoldMs":9999,"dimOverlayEnabled":true}"#.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(PocketGuardPreferencesSnapshot.self, from: badHold))
    }

    func testUserDefaultsStorePersistenceAndCorruptionHandling() throws {
        let suiteName = "PocketGuardPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsPocketGuardPreferencesStore(userDefaults: defaults)
        XCTAssertNil(try store.load().get())

        let snapshot = PocketGuardPreferencesSnapshot(
            isEnabled: true,
            trigger: .faceDownOnly,
            idleLockSeconds: 30,
            unlockHoldMs: 600,
            dimOverlayEnabled: true
        )
        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(try store.load().get(), snapshot)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsPocketGuardPreferencesStore.defaultStorageKey)
        if case .failure(let error) = store.load() {
            XCTAssertEqual(error, .corruptedData)
        } else {
            XCTFail("Expected corruptedData error")
        }

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertNil(try store.load().get())
    }

    @MainActor
    func testControllerMutationsErrorsAndReset() {
        let store = InMemoryPocketGuardPreferencesStore()
        let controller = PocketGuardPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setTrigger(.faceDownOnly))
        XCTAssertEqual(controller.snapshot.trigger, .faceDownOnly)
        XCTAssertEqual(store.saveCount, 1)

        XCTAssertTrue(controller.setTrigger(.faceDownOnly))
        XCTAssertEqual(store.saveCount, 1)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setIdleLockSeconds(60))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.idleLockSeconds, PocketGuardBounds.defaultIdleLockSeconds)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(store.clearCount, 1)
    }
}
