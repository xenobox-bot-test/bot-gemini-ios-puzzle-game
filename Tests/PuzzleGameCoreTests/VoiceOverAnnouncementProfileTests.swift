import XCTest
@testable import PuzzleGameCore

@MainActor
final class VoiceOverAnnouncementProfileTests: XCTestCase {
    func testVerbosityPresetsFormattingAndPersistenceRoundTrip() throws {
        let suiteName = "VoiceOverAnnouncementProfileTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsVoiceOverAnnouncementProfileStore(userDefaults: defaults)
        let controller = VoiceOverAnnouncementProfileController(store: store)

        XCTAssertEqual(controller.snapshot.verbosity, .standard)
        XCTAssertTrue(controller.setVerbosity(.detailed))
        XCTAssertTrue(controller.setCooldownMs(500))

        let moveMessage = controller.recordEvent(
            .moveCompleted(direction: "left", mergedCount: 2, scoreDelta: 16, comboCount: 3),
            atMillis: 1_000
        )
        XCTAssertEqual(moveMessage, "Moved left, 2 merged, +16 points, combo 3x.")

        let blockedByCooldown = controller.recordEvent(
            .invalidMove(direction: "up"),
            atMillis: 1_200
        )
        XCTAssertNil(blockedByCooldown)

        let invalidMessage = controller.recordEvent(
            .invalidMove(direction: "up"),
            atMillis: 1_500
        )
        XCTAssertEqual(invalidMessage, "Cannot move up. Board unchanged.")

        let reloaded = VoiceOverAnnouncementProfileController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationOffModeAndNoOpSaveGuards() {
        let store = InMemoryVoiceOverAnnouncementProfileStore()
        let controller = VoiceOverAnnouncementProfileController(store: store)

        XCTAssertFalse(controller.setCooldownMs(-1))
        XCTAssertEqual(controller.lastError, .invalidCooldown)
        XCTAssertFalse(controller.setCooldownMs(3_001))
        XCTAssertEqual(controller.lastError, .invalidCooldown)
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setVerbosity(.standard))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setVerbosity(.off))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertNil(controller.recordEvent(.milestoneReached(tileValue: 2048), atMillis: 100))

        XCTAssertTrue(controller.updateFlags(announceScoreDelta: true))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertFalse(controller.snapshot.announceScoreDelta)
    }

    func testCorruptedDataRejectedAndBlocksMutationsUntilReset() throws {
        let suiteName = "VoiceOverAnnouncementProfileCorruptedTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle.voiceOverAnnouncementProfile.v1"
        defaults.set(Data("not-json".utf8), forKey: key)

        let store = UserDefaultsVoiceOverAnnouncementProfileStore(userDefaults: defaults, key: key)
        let controller = VoiceOverAnnouncementProfileController(store: store)

        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setVerbosity(.minimal))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setCooldownMs(100))
        XCTAssertEqual(controller.lastError, .corruptedData)

        XCTAssertTrue(controller.reset())
        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.setVerbosity(.minimal))
        XCTAssertEqual(controller.snapshot.verbosity, .minimal)
    }

    func testUserDefaultsRejectsOffModeWithEnabledFlagsAsCorrupted() throws {
        let suiteName = "VoiceOverAnnouncementProfileInvalidStateTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle.voiceOverAnnouncementProfile.v1"
        let invalidSnapshot = VoiceOverAnnouncementProfileSnapshot(
            verbosity: .off,
            announceScoreDelta: true,
            announceComboCount: false,
            announceInvalidMoves: false,
            announceMilestones: false,
            cooldownMs: 250
        )
        defaults.set(try JSONEncoder().encode(invalidSnapshot), forKey: key)

        let store = UserDefaultsVoiceOverAnnouncementProfileStore(userDefaults: defaults, key: key)
        let controller = VoiceOverAnnouncementProfileController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
    }

    func testClockRollbackAndExtremeTimestampsDoNotSuppressOrOverflow() {
        let controller = VoiceOverAnnouncementProfileController()
        XCTAssertTrue(controller.setCooldownMs(500))

        XCTAssertNotNil(controller.recordEvent(.milestoneReached(tileValue: 512), atMillis: 10_000))
        XCTAssertNil(controller.recordEvent(.milestoneReached(tileValue: 1024), atMillis: 10_200))

        XCTAssertNotNil(controller.recordEvent(.milestoneReached(tileValue: 1024), atMillis: 2_000))
        XCTAssertNil(controller.recordEvent(.milestoneReached(tileValue: 2048), atMillis: 2_400))
        XCTAssertNotNil(controller.recordEvent(.milestoneReached(tileValue: 2048), atMillis: 2_500))

        XCTAssertNotNil(controller.recordEvent(.invalidMove(direction: "left"), atMillis: Int64.min + 1))
        XCTAssertNotNil(controller.recordEvent(.invalidMove(direction: "right"), atMillis: Int64.max))
    }
}
