import Foundation
import XCTest
@testable import PuzzleGameCore

final class MilestoneAudioCuePreferencesTests: XCTestCase {
    func testSnapshotDefaultsValidationAndControllerMutations() {
        let fallback = MilestoneAudioCuePreferencesSnapshot(minimumTileValue: 999)
        XCTAssertEqual(fallback.minimumTileValue, 256)
        XCTAssertTrue(fallback.shouldPlayCue(for: 256))
        XCTAssertFalse(fallback.shouldPlayCue(for: 128))

        let controller = MilestoneAudioCuePreferencesController()
        XCTAssertTrue(controller.snapshot.isEnabled)
        XCTAssertEqual(controller.snapshot.cueStyle, .chime)
        XCTAssertFalse(controller.setEnabled(true))
        XCTAssertTrue(controller.setEnabled(false))
        XCTAssertFalse(controller.snapshot.shouldPlayCue(for: 2048))

        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertFalse(controller.selectCueStyle(.chime))
        XCTAssertTrue(controller.selectCueStyle(.bell))
        XCTAssertEqual(controller.snapshot.cueStyle, .bell)

        XCTAssertFalse(controller.setMinimumTileValue(100))
        XCTAssertFalse(controller.setMinimumTileValue(256))
        XCTAssertTrue(controller.setMinimumTileValue(1024))
        XCTAssertFalse(controller.snapshot.shouldPlayCue(for: 512))
        XCTAssertTrue(controller.snapshot.shouldPlayCue(for: 1024))
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() throws {
        let suiteName = "MilestoneAudioCuePreferencesTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.milestone_audio_cue_preferences.v1"

        let store = UserDefaultsMilestoneAudioCuePreferencesStore(userDefaults: defaults, key: key)
        let controller = MilestoneAudioCuePreferencesController(store: store)
        XCTAssertTrue(controller.selectCueStyle(.synth))
        XCTAssertTrue(controller.setMinimumTileValue(512))

        let reloaded = MilestoneAudioCuePreferencesController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.cueStyle, .synth)
        XCTAssertEqual(reloaded.snapshot.minimumTileValue, 512)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"isEnabled":true,"cueStyle":"unknown","minimumTileValue":256}"#.utf8),
            Data(#"{"isEnabled":true,"cueStyle":"chime","minimumTileValue":300}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = MilestoneAudioCuePreferencesController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.setEnabled(false))
            XCTAssertFalse(corrupted.selectCueStyle(.bell))
            XCTAssertFalse(corrupted.setMinimumTileValue(128))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, MilestoneAudioCuePreferencesSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesAndErrorBanner() {
        let activeCard = MilestoneAudioCuePreferencesCardView(
            snapshot: MilestoneAudioCuePreferencesSnapshot(isEnabled: true, cueStyle: .bell, minimumTileValue: 512),
            onToggleEnabled: {},
            onSelectStyle: { _ in }
        )
        XCTAssertEqual(activeCard.visualState, .active)
        XCTAssertTrue(activeCard.accessibilitySummary.contains("Bell"))
        _ = activeCard.body

        let mutedCard = MilestoneAudioCuePreferencesCardView(
            snapshot: MilestoneAudioCuePreferencesSnapshot(isEnabled: false),
            onToggleEnabled: {}
        )
        XCTAssertEqual(mutedCard.visualState, .muted)
        XCTAssertTrue(mutedCard.accessibilitySummary.contains("muted"))
        _ = mutedCard.body

        let errorBanner = MilestoneAudioCuePreferencesErrorBannerView(error: .corruptedData, onReset: {})
        _ = errorBanner.body
    }
    #endif
}
