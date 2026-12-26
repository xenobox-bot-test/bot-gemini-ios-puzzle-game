import Foundation
import XCTest
@testable import PuzzleGameCore

final class TurnHintDelayPresetTests: XCTestCase {
    func testSnapshotDelaysGuardsAndStatusLabels() {
        let defaultSnapshot = TurnHintDelayPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.preset, .normal)
        XCTAssertTrue(defaultSnapshot.shortenForBeginners)
        XCTAssertTrue(defaultSnapshot.pauseWhenIdleOverLimit)
        XCTAssertEqual(defaultSnapshot.effectiveDelaySeconds(forIdleSeconds: 5.0), 6.0, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectiveDelaySeconds(forIdleSeconds: 5.0, isBeginnerMode: true), 4.5, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectiveDelaySeconds(forIdleSeconds: 60.0), 0.0)
        XCTAssertEqual(defaultSnapshot.effectiveDelaySeconds(forIdleSeconds: -1.0), 0.0)
        XCTAssertEqual(defaultSnapshot.effectiveDelaySeconds(forIdleSeconds: .nan), 0.0)
        XCTAssertEqual(defaultSnapshot.effectiveDelaySeconds(forIdleSeconds: .infinity), 0.0)
        XCTAssertEqual(defaultSnapshot.effectiveDelaySeconds(forIdleSeconds: -.infinity), 0.0)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Normal (beginner, idle-pause)")

        let off = TurnHintDelayPresetSnapshot(preset: .off, shortenForBeginners: true, pauseWhenIdleOverLimit: true)
        XCTAssertFalse(off.isEnabled)
        XCTAssertEqual(off.effectiveDelaySeconds(forIdleSeconds: 2.0, isBeginnerMode: true), 0.0)
        XCTAssertEqual(off.statusLabel, "Off")

        let rawRelaxed = TurnHintDelayPresetSnapshot(preset: .relaxed, shortenForBeginners: false, pauseWhenIdleOverLimit: false)
        XCTAssertEqual(rawRelaxed.effectiveDelaySeconds(forIdleSeconds: 120.0, isBeginnerMode: true), 10.0, accuracy: 0.001)
        XCTAssertEqual(rawRelaxed.statusLabel, "Relaxed")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = TurnHintDelayPresetController()
        XCTAssertFalse(controller.selectPreset(.normal))
        XCTAssertFalse(controller.setShortenForBeginners(true))
        XCTAssertFalse(controller.setPauseWhenIdleOverLimit(true))

        XCTAssertTrue(controller.selectPreset(.fast))
        XCTAssertTrue(controller.setPauseWhenIdleOverLimit(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Fast (beginner)")

        XCTAssertTrue(controller.selectPreset(.off))
        XCTAssertFalse(controller.setShortenForBeginners(false))
        XCTAssertFalse(controller.setPauseWhenIdleOverLimit(true))
        XCTAssertTrue(controller.snapshot.shortenForBeginners)
        XCTAssertFalse(controller.snapshot.pauseWhenIdleOverLimit)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TurnHintDelayPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.turn_hint_delay_preset.v1"

        let store = UserDefaultsTurnHintDelayPresetStore(userDefaults: defaults, key: key)
        let controller = TurnHintDelayPresetController(store: store)
        XCTAssertTrue(controller.selectPreset(.relaxed))
        XCTAssertTrue(controller.setShortenForBeginners(false))

        let reloaded = TurnHintDelayPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.preset, .relaxed)
        XCTAssertFalse(reloaded.snapshot.shortenForBeginners)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = TurnHintDelayPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectPreset(.off))
        XCTAssertFalse(corrupted.setShortenForBeginners(true))
        XCTAssertFalse(corrupted.setPauseWhenIdleOverLimit(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TurnHintDelayPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTurnHintDelayPresetStore: TurnHintDelayPresetStore {
            private(set) var clearCount = 0
            private let snapshot = TurnHintDelayPresetSnapshot()

            func load() throws -> TurnHintDelayPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TurnHintDelayPresetSnapshot) throws {
                throw TurnHintDelayPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTurnHintDelayPresetStore()
        let controller = TurnHintDelayPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectPreset(.fast))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TurnHintDelayPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = TurnHintDelayPresetCardView(
            snapshot: TurnHintDelayPresetSnapshot(preset: .off, shortenForBeginners: true, pauseWhenIdleOverLimit: true)
        )
        XCTAssertEqual(offCard.visualState, .disabled)
        XCTAssertEqual(offCard.beginnerButtonLabel, "Beginner: Disabled")
        XCTAssertEqual(offCard.idlePauseButtonLabel, "Idle Pause: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Turn hint delay: Off")
        _ = offCard.body

        let fastCard = TurnHintDelayPresetCardView(
            snapshot: TurnHintDelayPresetSnapshot(preset: .fast)
        )
        XCTAssertEqual(fastCard.visualState, .responsive)
        XCTAssertEqual(fastCard.beginnerButtonLabel, "Beginner: On")
        XCTAssertEqual(fastCard.idlePauseButtonLabel, "Idle Pause: On")
        _ = fastCard.body

        var selectedPreset: TurnHintDelayOption?
        var toggledBeginner = false
        var toggledIdle = false
        let normalCard = TurnHintDelayPresetCardView(
            snapshot: TurnHintDelayPresetSnapshot(preset: .normal, shortenForBeginners: true, pauseWhenIdleOverLimit: true),
            onSelectPreset: { selectedPreset = $0 },
            onToggleShortenForBeginners: { toggledBeginner = true },
            onTogglePauseWhenIdleOverLimit: { toggledIdle = true }
        )
        XCTAssertEqual(normalCard.visualState, .patient)
        XCTAssertEqual(normalCard.beginnerButtonLabel, "Beginner: On")
        XCTAssertEqual(normalCard.idlePauseButtonLabel, "Idle Pause: On")
        XCTAssertTrue(normalCard.accessibilitySummary.contains("Beginner boost enabled"))
        XCTAssertTrue(normalCard.accessibilitySummary.contains("Idle limit pause enabled"))
        normalCard.onSelectPreset?(.relaxed)
        normalCard.onToggleShortenForBeginners?()
        normalCard.onTogglePauseWhenIdleOverLimit?()
        XCTAssertEqual(selectedPreset, .relaxed)
        XCTAssertTrue(toggledBeginner)
        XCTAssertTrue(toggledIdle)
        _ = normalCard.body

        var didReset = false
        let errorBanner = TurnHintDelayPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
