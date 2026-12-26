import Foundation
import XCTest
@testable import PuzzleGameCore

final class MoveSoundPitchPresetTests: XCTestCase {
    func testSnapshotPitchCalculationsAndStatusLabels() {
        let defaultSnapshot = MoveSoundPitchPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.scale, .pentatonic)
        XCTAssertTrue(defaultSnapshot.scaleWithCombo)
        XCTAssertTrue(defaultSnapshot.respectSilentMode)
        XCTAssertEqual(defaultSnapshot.pitchMultiplier(forComboCount: 0), 1.0)
        XCTAssertEqual(defaultSnapshot.pitchMultiplier(forComboCount: -3), 1.0)
        XCTAssertEqual(defaultSnapshot.pitchMultiplier(forComboCount: 1), 1.0, accuracy: 0.001)
        XCTAssertGreaterThan(defaultSnapshot.pitchMultiplier(forComboCount: 4), 1.0)
        XCTAssertEqual(defaultSnapshot.pitchMultiplier(forComboCount: 4, isMuted: true), 0.0)
        XCTAssertEqual(defaultSnapshot.pitchMultiplier(forComboCount: 12), defaultSnapshot.pitchMultiplier(forComboCount: 8), accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Pentatonic (combo, silent-safe)")

        let flat = MoveSoundPitchPresetSnapshot(scale: .flat, scaleWithCombo: true, respectSilentMode: true)
        XCTAssertFalse(flat.isPitchVaried)
        XCTAssertEqual(flat.pitchMultiplier(forComboCount: 5), 1.0)
        XCTAssertEqual(flat.pitchMultiplier(forComboCount: 5, isMuted: true), 0.0)
        XCTAssertEqual(flat.statusLabel, "Flat (silent-safe)")

        let flatUnmuted = MoveSoundPitchPresetSnapshot(scale: .flat, scaleWithCombo: true, respectSilentMode: false)
        XCTAssertEqual(flatUnmuted.pitchMultiplier(forComboCount: 5, isMuted: true), 1.0)
        XCTAssertEqual(flatUnmuted.statusLabel, "Flat")

        let unmutedArcade = MoveSoundPitchPresetSnapshot(scale: .arcade, scaleWithCombo: true, respectSilentMode: false)
        XCTAssertGreaterThan(unmutedArcade.pitchMultiplier(forComboCount: 5, isMuted: true), 1.0)
        XCTAssertEqual(unmutedArcade.statusLabel, "Arcade (combo)")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = MoveSoundPitchPresetController()
        XCTAssertFalse(controller.selectScale(.pentatonic))
        XCTAssertFalse(controller.setScaleWithCombo(true))
        XCTAssertFalse(controller.setRespectSilentMode(true))

        XCTAssertTrue(controller.selectScale(.arcade))
        XCTAssertTrue(controller.setRespectSilentMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Arcade (combo)")

        XCTAssertTrue(controller.selectScale(.flat))
        XCTAssertFalse(controller.setScaleWithCombo(false))
        XCTAssertTrue(controller.snapshot.scaleWithCombo)
        XCTAssertTrue(controller.setRespectSilentMode(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Flat (silent-safe)")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "MoveSoundPitchPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.move_sound_pitch_preset.v1"

        let store = UserDefaultsMoveSoundPitchPresetStore(userDefaults: defaults, key: key)
        let controller = MoveSoundPitchPresetController(store: store)
        XCTAssertTrue(controller.selectScale(.ascending))
        XCTAssertTrue(controller.setScaleWithCombo(false))

        let reloaded = MoveSoundPitchPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.scale, .ascending)
        XCTAssertFalse(reloaded.snapshot.scaleWithCombo)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = MoveSoundPitchPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectScale(.flat))
        XCTAssertFalse(corrupted.setScaleWithCombo(true))
        XCTAssertFalse(corrupted.setRespectSilentMode(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, MoveSoundPitchPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveMoveSoundPitchPresetStore: MoveSoundPitchPresetStore {
            private(set) var clearCount = 0
            private let snapshot = MoveSoundPitchPresetSnapshot()

            func load() throws -> MoveSoundPitchPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: MoveSoundPitchPresetSnapshot) throws {
                throw MoveSoundPitchPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveMoveSoundPitchPresetStore()
        let controller = MoveSoundPitchPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectScale(.arcade))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, MoveSoundPitchPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let flatCard = MoveSoundPitchPresetCardView(
            snapshot: MoveSoundPitchPresetSnapshot(scale: .flat, scaleWithCombo: true, respectSilentMode: true)
        )
        XCTAssertEqual(flatCard.visualState, .flat)
        XCTAssertEqual(flatCard.comboButtonLabel, "Combo: Disabled")
        XCTAssertEqual(flatCard.accessibilitySummary, "Move sound pitch: Flat (silent-safe). Silent mode respected")
        _ = flatCard.body

        let flatUnmutedCard = MoveSoundPitchPresetCardView(
            snapshot: MoveSoundPitchPresetSnapshot(scale: .flat, scaleWithCombo: true, respectSilentMode: false)
        )
        XCTAssertEqual(flatUnmutedCard.comboButtonLabel, "Combo: Disabled")
        XCTAssertEqual(flatUnmutedCard.accessibilitySummary, "Move sound pitch: Flat")
        _ = flatUnmutedCard.body

        let melodicCard = MoveSoundPitchPresetCardView(
            snapshot: MoveSoundPitchPresetSnapshot(scale: .ascending)
        )
        XCTAssertEqual(melodicCard.visualState, .melodic)
        _ = melodicCard.body

        var selectedScale: MoveSoundPitchScale?
        var toggledCombo = false
        var toggledSilent = false
        let arcadeCard = MoveSoundPitchPresetCardView(
            snapshot: MoveSoundPitchPresetSnapshot(scale: .arcade, scaleWithCombo: true, respectSilentMode: true),
            onSelectScale: { selectedScale = $0 },
            onToggleScaleWithCombo: { toggledCombo = true },
            onToggleRespectSilentMode: { toggledSilent = true }
        )
        XCTAssertEqual(arcadeCard.visualState, .energetic)
        XCTAssertEqual(arcadeCard.comboButtonLabel, "Combo: On")
        XCTAssertTrue(arcadeCard.accessibilitySummary.contains("Combo pitch scaling enabled"))
        XCTAssertTrue(arcadeCard.accessibilitySummary.contains("Silent mode respected"))
        arcadeCard.onSelectScale?(.pentatonic)
        arcadeCard.onToggleScaleWithCombo?()
        arcadeCard.onToggleRespectSilentMode?()
        XCTAssertEqual(selectedScale, .pentatonic)
        XCTAssertTrue(toggledCombo)
        XCTAssertTrue(toggledSilent)
        _ = arcadeCard.body

        var didReset = false
        let errorBanner = MoveSoundPitchPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
