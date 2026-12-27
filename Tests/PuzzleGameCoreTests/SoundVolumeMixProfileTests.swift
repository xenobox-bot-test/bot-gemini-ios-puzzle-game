import Foundation
import XCTest
@testable import PuzzleGameCore

final class SoundVolumeMixProfileTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.sound.volume.mix.profile.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testMixerVolumesMuteAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.sound_volume_mix_profile.v1"
        let store = UserDefaultsSoundVolumeMixProfileStore(userDefaults: defaults, key: key)
        let controller = SoundVolumeMixProfileController(store: store)

        XCTAssertFalse(controller.snapshot.isMuted)
        XCTAssertEqual(controller.snapshot.summaryLabel, "Master 85%")
        XCTAssertEqual(controller.snapshot.effectiveVolume(for: .effects), 0.85 * 0.9, accuracy: 0.0001)

        XCTAssertTrue(controller.setMasterVolume(0.5))
        XCTAssertTrue(controller.setVolume(0.4, for: .ambience))
        XCTAssertEqual(controller.snapshot.effectiveVolume(for: .ambience), 0.2, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.summaryLabel, "Master 50%")

        XCTAssertTrue(controller.setMuted(true))
        XCTAssertEqual(controller.snapshot.effectiveVolume(for: .effects), 0.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.summaryLabel, "Muted")

        let reloaded = SoundVolumeMixProfileController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, SoundVolumeMixProfileSnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationNoOpSaveAndSaveFailureGuards() {
        let store = CountingSoundVolumeMixProfileStore()
        let controller = SoundVolumeMixProfileController(store: store)

        XCTAssertTrue(controller.setMuted(false))
        XCTAssertTrue(controller.setMasterVolume(0.85))
        XCTAssertTrue(controller.setVolume(0.9, for: .effects))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertFalse(controller.setMasterVolume(-0.1))
        XCTAssertEqual(controller.lastError, .invalidVolume)
        XCTAssertFalse(controller.setMasterVolume(1.5))
        XCTAssertEqual(controller.lastError, .invalidVolume)
        XCTAssertFalse(controller.setVolume(.nan, for: .ambience))
        XCTAssertEqual(controller.lastError, .invalidVolume)
        XCTAssertEqual(store.saveCallCount, 0)

        store.shouldFailSave = true
        XCTAssertFalse(controller.setMuted(true))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertFalse(controller.snapshot.isMuted)
        controller.clearError()
        XCTAssertNil(controller.lastError)
    }

    func testCorruptedDataRejectedAndBlocksMutationsUntilReset() {
        let defaults = makeIsolatedDefaults()
        let key = "test.sound_volume_mix_profile.corrupted.v1"
        let store = UserDefaultsSoundVolumeMixProfileStore(userDefaults: defaults, key: key)

        defaults.set(Data("corrupt".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? SoundVolumeMixProfileError, .corruptedData)
        }

        let invalidMaster = SoundVolumeMixProfileSnapshot(masterVolume: 2.0)
        defaults.set(try! JSONEncoder().encode(invalidMaster), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? SoundVolumeMixProfileError, .corruptedData)
        }

        let unknownChannel = SoundVolumeMixProfileSnapshot(channelVolumes: ["voice": 0.5])
        defaults.set(try! JSONEncoder().encode(unknownChannel), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? SoundVolumeMixProfileError, .corruptedData)
        }

        let counting = CountingSoundVolumeMixProfileStore()
        counting.shouldFailLoad = true
        let controller = SoundVolumeMixProfileController(store: counting)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setMuted(true))
        XCTAssertFalse(controller.setMasterVolume(0.5))
        XCTAssertFalse(controller.setVolume(0.2, for: .effects))
        XCTAssertEqual(counting.saveCallCount, 0)

        controller.reset()
        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.setMuted(true))
        XCTAssertEqual(counting.saveCallCount, 1)
    }
}

private final class CountingSoundVolumeMixProfileStore: SoundVolumeMixProfileStore {
    var snapshot: SoundVolumeMixProfileSnapshot?
    var saveCallCount = 0
    var shouldFailLoad = false
    var shouldFailSave = false

    func load() throws -> SoundVolumeMixProfileSnapshot? {
        if shouldFailLoad {
            throw SoundVolumeMixProfileError.corruptedData
        }
        return snapshot
    }

    func save(_ snapshot: SoundVolumeMixProfileSnapshot) throws {
        saveCallCount += 1
        if shouldFailSave {
            throw SoundVolumeMixProfileError.saveFailed
        }
        self.snapshot = snapshot
    }

    func clear() {
        snapshot = nil
        shouldFailLoad = false
    }
}
