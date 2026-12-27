import XCTest
@testable import PuzzleGameCore

final class BoardRotationLockPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsAndNoOpSaveGuard() {
        let store = InMemoryBoardRotationLockPreferencesStore()
        let controller = BoardRotationLockPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.lockMode, .portraitOnly)
        XCTAssertFalse(controller.snapshot.allowUpsideDownPortrait)
        XCTAssertTrue(controller.snapshot.respectSystemOrientationLock)
        XCTAssertEqual(controller.snapshot.lockedAngleDegrees, 0)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setLockMode(.portraitOnly))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setLockMode(.followDevice))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setLockMode(.followDevice))
        XCTAssertEqual(store.saveCallCount, 1)
    }

    func testEffectiveOrientationAcrossModesAndSystemLock() {
        let followNoUpsideDown = BoardRotationLockPreferencesSnapshot(
            lockMode: .followDevice,
            allowUpsideDownPortrait: false,
            respectSystemOrientationLock: true
        )
        XCTAssertEqual(
            followNoUpsideDown.effectiveOrientation(for: .landscapeLeft, current: .portrait, systemLocked: true),
            .portrait
        )
        XCTAssertEqual(
            followNoUpsideDown.effectiveOrientation(for: .landscapeLeft, current: .portrait, systemLocked: false),
            .landscapeLeft
        )
        XCTAssertEqual(
            followNoUpsideDown.effectiveOrientation(for: .portraitUpsideDown, current: .portrait, systemLocked: false),
            .portrait
        )

        let portraitOnlyWithUpsideDown = BoardRotationLockPreferencesSnapshot(
            lockMode: .portraitOnly,
            allowUpsideDownPortrait: true,
            respectSystemOrientationLock: false
        )
        XCTAssertEqual(
            portraitOnlyWithUpsideDown.effectiveOrientation(for: .landscapeRight, current: .portrait, systemLocked: true),
            .portrait
        )
        XCTAssertEqual(
            portraitOnlyWithUpsideDown.effectiveOrientation(for: .portraitUpsideDown, current: .portrait, systemLocked: true),
            .portraitUpsideDown
        )

        let landscapeOnly = BoardRotationLockPreferencesSnapshot(lockMode: .landscapeOnly)
        XCTAssertEqual(
            landscapeOnly.effectiveOrientation(for: .portrait, current: .landscapeLeft, systemLocked: false),
            .landscapeLeft
        )
        XCTAssertEqual(
            landscapeOnly.effectiveOrientation(for: .portrait, current: .portrait, systemLocked: false),
            .landscapeRight
        )

        let lockedAngle = BoardRotationLockPreferencesSnapshot(lockMode: .lockedAngle, lockedAngleDegrees: 270)
        XCTAssertEqual(
            lockedAngle.effectiveOrientation(for: .portrait, current: .portrait, systemLocked: false),
            .landscapeLeft
        )
    }

    @MainActor
    func testAngleValidationAndPersistenceFailure() {
        let store = InMemoryBoardRotationLockPreferencesStore()
        let controller = BoardRotationLockPreferencesController(store: store)

        XCTAssertFalse(controller.setLockedAngleDegrees(45))
        XCTAssertEqual(controller.error, .invalidLockAngle(45))
        XCTAssertFalse(controller.setLockedAngleDegrees(-90))
        XCTAssertEqual(controller.error, .invalidLockAngle(-90))
        XCTAssertEqual(controller.snapshot.lockedAngleDegrees, 0)

        XCTAssertTrue(controller.setLockedAngleDegrees(180))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.lockedAngleDegrees, 180)

        store.saveError = .persistenceFailure("disk full")
        XCTAssertFalse(controller.setLockMode(.landscapeOnly))
        XCTAssertEqual(controller.snapshot.lockMode, .portraitOnly)
        XCTAssertEqual(controller.error, .persistenceFailure("disk full"))
    }

    @MainActor
    func testUserDefaultsRoundTripAndInvalidAngleDecodeRejection() {
        let suiteName = "BoardRotationLockPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.board_rotation_lock_preferences"
        let store = UserDefaultsBoardRotationLockPreferencesStore(userDefaults: defaults, key: key)
        let controller = BoardRotationLockPreferencesController(store: store)

        XCTAssertTrue(controller.setLockMode(.lockedAngle))
        XCTAssertTrue(controller.setLockedAngleDegrees(90))
        XCTAssertTrue(controller.setAllowUpsideDownPortrait(true))
        XCTAssertTrue(controller.setRespectSystemOrientationLock(false))

        let reloaded = BoardRotationLockPreferencesController(store: store)
        XCTAssertEqual(reloaded.snapshot.lockMode, .lockedAngle)
        XCTAssertEqual(reloaded.snapshot.lockedAngleDegrees, 90)
        XCTAssertTrue(reloaded.snapshot.allowUpsideDownPortrait)
        XCTAssertFalse(reloaded.snapshot.respectSystemOrientationLock)

        let invalidPayload = #"{"lockMode":"lockedAngle","allowUpsideDownPortrait":false,"respectSystemOrientationLock":true,"lockedAngleDegrees":135}"#
        defaults.set(Data(invalidPayload.utf8), forKey: key)

        let corrupted = BoardRotationLockPreferencesController(store: store)
        XCTAssertTrue(corrupted.isCorrupted)
        XCTAssertEqual(corrupted.error, .corruptedData)
        XCTAssertFalse(corrupted.setLockedAngleDegrees(90))

        XCTAssertTrue(corrupted.reset())
        XCTAssertFalse(corrupted.isCorrupted)
        XCTAssertNil(corrupted.error)
        XCTAssertTrue(corrupted.setLockMode(.followDevice))
        XCTAssertEqual(corrupted.snapshot.lockMode, .followDevice)
    }
}
