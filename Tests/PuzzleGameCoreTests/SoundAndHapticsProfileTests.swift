import Foundation
import XCTest
@testable import PuzzleGameCore

final class SoundAndHapticsProfileTests: XCTestCase {
    func testPresetsAndVolumeClamping() {
        var snapshot = SoundAndHapticsProfileSnapshot()
        snapshot.applyPreset(.arcade)
        XCTAssertEqual(snapshot.sfxVolume, 1.0)
        XCTAssertEqual(snapshot.hapticIntensity, .strong)
        XCTAssertTrue(snapshot.effectiveHapticsEnabled)

        snapshot.applyPreset(.silent)
        XCTAssertTrue(snapshot.masterMuted)
        XCTAssertEqual(snapshot.effectiveSfxVolume, 0.0)
        XCTAssertFalse(snapshot.effectiveHapticsEnabled)

        snapshot.setMasterMuted(false)
        snapshot.setSfxEnabled(true)
        snapshot.setSfxVolume(1.8)
        XCTAssertEqual(snapshot.sfxVolume, 1.0)
        snapshot.setSfxVolume(-0.4)
        XCTAssertEqual(snapshot.sfxVolume, 0.0)
        snapshot.setSfxVolume(.nan)
        XCTAssertEqual(snapshot.sfxVolume, 0.0)
    }

    func testUserDefaultsStoreRoundTripAndErrors() throws {
        let suiteName = "SoundAndHapticsProfileTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.sound_haptics_profile.v1"
        let store = UserDefaultsSoundAndHapticsProfileStore(userDefaults: defaults, key: key)
        XCTAssertNil(try store.load())

        var snapshot = SoundAndHapticsProfileSnapshot()
        snapshot.applyPreset(.minimal)
        try store.save(snapshot)
        XCTAssertEqual(try store.load(), snapshot)

        defaults.set(Data("broken".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? SoundAndHapticsProfileError, .corruptedData)
        }

        let future = SoundAndHapticsProfileSnapshot(schemaVersion: 4)
        try store.save(future)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? SoundAndHapticsProfileError, .unsupportedSchemaVersion(4))
        }

        store.clear()
        XCTAssertNil(try store.load())
    }

    func testControllerValidationAndRecovery() {
        let store = InMemorySoundAndHapticsProfileStore()
        let controller = SoundAndHapticsProfileController(store: store, defaultPreset: .classic)

        XCTAssertFalse(controller.updateSfxVolume(1.5))
        XCTAssertEqual(controller.lastError, .invalidVolumeRange)

        XCTAssertTrue(controller.updateSfxVolume(0.5))
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot.sfxVolume, 0.5)

        controller.selectPreset(.silent)
        XCTAssertTrue(controller.snapshot.masterMuted)

        controller.reset(to: .arcade)
        XCTAssertEqual(controller.snapshot.preset, .arcade)
        XCTAssertFalse(controller.snapshot.masterMuted)
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testSoundAndHapticsProfileCardSummary() {
        var snapshot = SoundAndHapticsProfileSnapshot()
        snapshot.applyPreset(.classic)
        let card = SoundAndHapticsProfileCardView(snapshot: snapshot)
        XCTAssertEqual(card.volumePercentageText, "75%")
        XCTAssertEqual(card.statusSummary, "SFX 75% · Haptics Medium")

        snapshot.setMasterMuted(true)
        let mutedCard = SoundAndHapticsProfileCardView(snapshot: snapshot)
        XCTAssertEqual(mutedCard.statusSummary, "Muted")
    }
    #endif
}
