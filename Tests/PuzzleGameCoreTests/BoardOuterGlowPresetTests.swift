import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardOuterGlowPresetTests: XCTestCase {
    func testSnapshotRadiusGuardsAndStatusLabels() {
        let defaultSnapshot = BoardOuterGlowPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.intensity, .gentle)
        XCTAssertTrue(defaultSnapshot.pulseOnCombo)
        XCTAssertTrue(defaultSnapshot.dimInLowPowerMode)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.effectiveRadiusPoints(isComboActive: false, lowPowerModeEnabled: false), 4.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveRadiusPoints(isComboActive: true, lowPowerModeEnabled: false), 5.2, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveRadiusPoints(isComboActive: true, lowPowerModeEnabled: true), 2.6, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Gentle (combo-pulse, power-dim)")

        let off = BoardOuterGlowPresetSnapshot(
            intensity: .off,
            pulseOnCombo: true,
            dimInLowPowerMode: true
        )
        XCTAssertFalse(off.isEnabled)
        XCTAssertEqual(off.effectiveRadiusPoints(isComboActive: true, lowPowerModeEnabled: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(off.statusLabel, "Off")

        let radiantPlain = BoardOuterGlowPresetSnapshot(
            intensity: .radiant,
            pulseOnCombo: false,
            dimInLowPowerMode: false
        )
        XCTAssertEqual(radiantPlain.effectiveRadiusPoints(isComboActive: true, lowPowerModeEnabled: true), 14.0, accuracy: 0.0001)
        XCTAssertEqual(radiantPlain.statusLabel, "Radiant")
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardOuterGlowPresetController()
        XCTAssertFalse(controller.selectIntensity(.gentle))
        XCTAssertFalse(controller.setPulseOnCombo(true))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))

        XCTAssertTrue(controller.selectIntensity(.luminous))
        XCTAssertTrue(controller.setDimInLowPowerMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Luminous (combo-pulse)")

        XCTAssertTrue(controller.selectIntensity(.off))
        XCTAssertFalse(controller.setPulseOnCombo(false))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))
        XCTAssertTrue(controller.snapshot.pulseOnCombo)
        XCTAssertFalse(controller.snapshot.dimInLowPowerMode)

        XCTAssertTrue(controller.selectIntensity(.radiant))
        XCTAssertTrue(controller.setPulseOnCombo(false))
        XCTAssertFalse(controller.snapshot.pulseOnCombo)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardOuterGlowPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_outer_glow_preset.v1"

        let store = UserDefaultsBoardOuterGlowPresetStore(userDefaults: defaults, key: key)
        let controller = BoardOuterGlowPresetController(store: store)
        XCTAssertTrue(controller.selectIntensity(.radiant))
        XCTAssertTrue(controller.setPulseOnCombo(false))

        let reloaded = BoardOuterGlowPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.intensity, .radiant)
        XCTAssertFalse(reloaded.snapshot.pulseOnCombo)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardOuterGlowPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectIntensity(.off))
        XCTAssertFalse(corrupted.setPulseOnCombo(true))
        XCTAssertFalse(corrupted.setDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardOuterGlowPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardOuterGlowPresetStore: BoardOuterGlowPresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardOuterGlowPresetSnapshot()

            func load() throws -> BoardOuterGlowPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardOuterGlowPresetSnapshot) throws {
                throw BoardOuterGlowPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardOuterGlowPresetStore()
        let controller = BoardOuterGlowPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectIntensity(.luminous))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardOuterGlowPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = BoardOuterGlowPresetCardView(
            snapshot: BoardOuterGlowPresetSnapshot(intensity: .off, pulseOnCombo: true, dimInLowPowerMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.comboPulseButtonLabel, "Combo Pulse: Disabled")
        XCTAssertEqual(offCard.powerDimButtonLabel, "Power Dim: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board outer glow: Off")
        _ = offCard.body

        let gentleCard = BoardOuterGlowPresetCardView(
            snapshot: BoardOuterGlowPresetSnapshot(intensity: .gentle, pulseOnCombo: true, dimInLowPowerMode: false)
        )
        XCTAssertEqual(gentleCard.visualState, .soft)
        XCTAssertEqual(gentleCard.comboPulseButtonLabel, "Combo Pulse: On")
        XCTAssertEqual(gentleCard.powerDimButtonLabel, "Power Dim: Off")
        _ = gentleCard.body

        var selectedIntensity: BoardOuterGlowIntensity?
        var toggledPulse = false
        var toggledDim = false
        let radiantCard = BoardOuterGlowPresetCardView(
            snapshot: BoardOuterGlowPresetSnapshot(intensity: .radiant, pulseOnCombo: true, dimInLowPowerMode: true),
            onSelectIntensity: { selectedIntensity = $0 },
            onTogglePulseOnCombo: { toggledPulse = true },
            onToggleDimInLowPowerMode: { toggledDim = true }
        )
        XCTAssertEqual(radiantCard.visualState, .glowing)
        XCTAssertTrue(radiantCard.accessibilitySummary.contains("Pulses during active combos"))
        XCTAssertTrue(radiantCard.accessibilitySummary.contains("Dimmed in low power mode"))
        radiantCard.onSelectIntensity?(.luminous)
        radiantCard.onTogglePulseOnCombo?()
        radiantCard.onToggleDimInLowPowerMode?()
        XCTAssertEqual(selectedIntensity, .luminous)
        XCTAssertTrue(toggledPulse)
        XCTAssertTrue(toggledDim)
        _ = radiantCard.body

        var didReset = false
        let errorBanner = BoardOuterGlowPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
