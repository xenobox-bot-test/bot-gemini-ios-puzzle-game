import XCTest
@testable import PuzzleGameCore

final class OrigamiFoldPreferencesTests: XCTestCase {
    func testSnapshotClampsOutOfRangeValues() {
        let low = OrigamiFoldPreferencesSnapshot(
            isEnabled: true,
            material: .paper,
            creaseAngleDegrees: 1,
            foldDurationMs: 10,
            respectReduceMotion: true
        )
        XCTAssertEqual(low.creaseAngleDegrees, OrigamiFoldBounds.minCreaseAngleDegrees)
        XCTAssertEqual(low.foldDurationMs, OrigamiFoldBounds.minFoldDurationMs)

        let high = OrigamiFoldPreferencesSnapshot(
            isEnabled: true,
            material: .foil,
            creaseAngleDegrees: 180,
            foldDurationMs: 2000,
            respectReduceMotion: false
        )
        XCTAssertEqual(high.creaseAngleDegrees, OrigamiFoldBounds.maxCreaseAngleDegrees)
        XCTAssertEqual(high.foldDurationMs, OrigamiFoldBounds.maxFoldDurationMs)
    }

    func testFoldProgressCreaseAngleReduceMotionAndNonFiniteGuards() {
        let snapshot = OrigamiFoldPreferencesSnapshot(
            isEnabled: true,
            material: .linen,
            creaseAngleDegrees: 60,
            foldDurationMs: 200,
            respectReduceMotion: true
        )
        XCTAssertEqual(snapshot.foldProgress(elapsedMs: 0, reduceMotionEnabled: false), 0)
        XCTAssertEqual(snapshot.currentCreaseAngle(elapsedMs: 0, reduceMotionEnabled: false), 60, accuracy: 1e-9)
        XCTAssertEqual(snapshot.foldProgress(elapsedMs: 100, reduceMotionEnabled: false), 0.5, accuracy: 1e-9)
        XCTAssertEqual(snapshot.currentCreaseAngle(elapsedMs: 100, reduceMotionEnabled: false), 30, accuracy: 1e-9)
        XCTAssertEqual(snapshot.foldProgress(elapsedMs: 200, reduceMotionEnabled: false), 1.0)
        XCTAssertEqual(snapshot.currentCreaseAngle(elapsedMs: 200, reduceMotionEnabled: false), 0)
        XCTAssertEqual(snapshot.currentCreaseAngle(elapsedMs: 50, reduceMotionEnabled: true), 0)
        XCTAssertEqual(snapshot.foldProgress(elapsedMs: .nan, reduceMotionEnabled: false), 1.0)
        XCTAssertEqual(snapshot.foldProgress(elapsedMs: .infinity, reduceMotionEnabled: false), 1.0)
        XCTAssertEqual(snapshot.foldProgress(elapsedMs: -10, reduceMotionEnabled: false), 1.0)
    }

    func testCodableRoundTripAndInvalidRangeRejection() throws {
        let original = OrigamiFoldPreferencesSnapshot(
            isEnabled: true,
            material: .foil,
            creaseAngleDegrees: 75,
            foldDurationMs: 400,
            respectReduceMotion: false
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(OrigamiFoldPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalid = #"{"isEnabled":true,"material":"paper","creaseAngleDegrees":5,"foldDurationMs":260,"respectReduceMotion":true}"#.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(OrigamiFoldPreferencesSnapshot.self, from: invalid))
    }

    func testUserDefaultsStorePersistenceAndCorruptionHandling() throws {
        let suiteName = "OrigamiFoldPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsOrigamiFoldPreferencesStore(userDefaults: defaults)
        XCTAssertNil(try store.load().get())

        let snapshot = OrigamiFoldPreferencesSnapshot(
            isEnabled: true,
            material: .linen,
            creaseAngleDegrees: 35,
            foldDurationMs: 320,
            respectReduceMotion: true
        )
        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(try store.load().get(), snapshot)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsOrigamiFoldPreferencesStore.defaultStorageKey)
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
        let store = InMemoryOrigamiFoldPreferencesStore()
        let controller = OrigamiFoldPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setMaterial(.foil))
        XCTAssertEqual(controller.snapshot.material, .foil)
        XCTAssertEqual(store.saveCount, 1)

        XCTAssertTrue(controller.setMaterial(.foil))
        XCTAssertEqual(store.saveCount, 1)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setCreaseAngleDegrees(70))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.creaseAngleDegrees, OrigamiFoldBounds.defaultCreaseAngleDegrees)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(store.clearCount, 1)
    }
}
