import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardCornerGlowPresetTests: XCTestCase {
    func testSnapshotRadiusGuardsAndStatusLabels() {
        let defaultSnapshot = BoardCornerGlowPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.intensity, .faint)
        XCTAssertTrue(defaultSnapshot.pulseOnNewBest)
        XCTAssertTrue(defaultSnapshot.disableInLowPowerMode)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.effectiveRadiusPoints(isNewBest: false, lowPowerModeEnabled: false), 6.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveRadiusPoints(isNewBest: true, lowPowerModeEnabled: false), 7.5, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveRadiusPoints(isNewBest: true, lowPowerModeEnabled: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Faint (best-pulse, power-safe)")

        let off = BoardCornerGlowPresetSnapshot(
            intensity: .off,
            pulseOnNewBest: true,
            disableInLowPowerMode: true
        )
        XCTAssertFalse(off.isEnabled)
        XCTAssertEqual(off.effectiveRadiusPoints(isNewBest: true, lowPowerModeEnabled: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(off.statusLabel, "Off")

        let brightPlain = BoardCornerGlowPresetSnapshot(
            intensity: .bright,
            pulseOnNewBest: false,
            disableInLowPowerMode: false
        )
        XCTAssertEqual(brightPlain.effectiveRadiusPoints(isNewBest: false, lowPowerModeEnabled: true), 20.0, accuracy: 0.0001)
        XCTAssertEqual(brightPlain.statusLabel, "Bright")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardCornerGlowPresetController()
        XCTAssertFalse(controller.selectIntensity(.faint))
        XCTAssertFalse(controller.setPulseOnNewBest(true))
        XCTAssertFalse(controller.setDisableInLowPowerMode(true))

        XCTAssertTrue(controller.selectIntensity(.warm))
        XCTAssertTrue(controller.setDisableInLowPowerMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Warm (best-pulse)")

        XCTAssertTrue(controller.selectIntensity(.off))
        XCTAssertFalse(controller.setPulseOnNewBest(false))
        XCTAssertFalse(controller.setDisableInLowPowerMode(true))
        XCTAssertTrue(controller.snapshot.pulseOnNewBest)
        XCTAssertFalse(controller.snapshot.disableInLowPowerMode)

        XCTAssertTrue(controller.selectIntensity(.bright))
        XCTAssertTrue(controller.setPulseOnNewBest(false))
        XCTAssertFalse(controller.snapshot.pulseOnNewBest)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardCornerGlowPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_corner_glow_preset.v1"

        let store = UserDefaultsBoardCornerGlowPresetStore(userDefaults: defaults, key: key)
        let controller = BoardCornerGlowPresetController(store: store)
        XCTAssertTrue(controller.selectIntensity(.bright))
        XCTAssertTrue(controller.setPulseOnNewBest(false))

        let reloaded = BoardCornerGlowPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.intensity, .bright)
        XCTAssertFalse(reloaded.snapshot.pulseOnNewBest)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardCornerGlowPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectIntensity(.off))
        XCTAssertFalse(corrupted.setPulseOnNewBest(true))
        XCTAssertFalse(corrupted.setDisableInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardCornerGlowPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardCornerGlowPresetStore: BoardCornerGlowPresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardCornerGlowPresetSnapshot()

            func load() throws -> BoardCornerGlowPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardCornerGlowPresetSnapshot) throws {
                throw BoardCornerGlowPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardCornerGlowPresetStore()
        let controller = BoardCornerGlowPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectIntensity(.warm))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardCornerGlowPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = BoardCornerGlowPresetCardView(
            snapshot: BoardCornerGlowPresetSnapshot(intensity: .off, pulseOnNewBest: true, disableInLowPowerMode: true)
        )
        XCTAssertEqual(offCard.visualState, .inactive)
        XCTAssertEqual(offCard.bestPulseButtonLabel, "Best Pulse: Disabled")
        XCTAssertEqual(offCard.powerSafeButtonLabel, "Power-Safe: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board corner glow: Off")
        _ = offCard.body

        let ambientCard = BoardCornerGlowPresetCardView(
            snapshot: BoardCornerGlowPresetSnapshot(intensity: .faint, pulseOnNewBest: true, disableInLowPowerMode: false)
        )
        XCTAssertEqual(ambientCard.visualState, .ambient)
        XCTAssertEqual(ambientCard.bestPulseButtonLabel, "Best Pulse: On")
        XCTAssertEqual(ambientCard.powerSafeButtonLabel, "Power-Safe: Off")
        _ = ambientCard.body

        var selectedIntensity: BoardCornerGlowIntensity?
        var toggledPulse = false
        var toggledPower = false
        let radiantCard = BoardCornerGlowPresetCardView(
            snapshot: BoardCornerGlowPresetSnapshot(intensity: .bright, pulseOnNewBest: true, disableInLowPowerMode: true),
            onSelectIntensity: { selectedIntensity = $0 },
            onTogglePulseOnNewBest: { toggledPulse = true },
            onToggleDisableInLowPowerMode: { toggledPower = true }
        )
        XCTAssertEqual(radiantCard.visualState, .radiant)
        XCTAssertEqual(radiantCard.bestPulseButtonLabel, "Best Pulse: On")
        XCTAssertEqual(radiantCard.powerSafeButtonLabel, "Power-Safe: On")
        XCTAssertTrue(radiantCard.accessibilitySummary.contains("Pulses on new best score"))
        XCTAssertTrue(radiantCard.accessibilitySummary.contains("Disabled in Low Power Mode"))
        radiantCard.onSelectIntensity?(.warm)
        radiantCard.onTogglePulseOnNewBest?()
        radiantCard.onToggleDisableInLowPowerMode?()
        XCTAssertEqual(selectedIntensity, .warm)
        XCTAssertTrue(toggledPulse)
        XCTAssertTrue(toggledPower)
        _ = radiantCard.body

        var didReset = false
        let errorBanner = BoardCornerGlowPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
