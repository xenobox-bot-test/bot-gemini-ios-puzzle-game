import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardGlowFramePresetTests: XCTestCase {
    func testSnapshotGlowRadiusAndStatusLabels() {
        let defaultSnapshot = BoardGlowFramePresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .soft)
        XCTAssertTrue(defaultSnapshot.pulseOnCombo)
        XCTAssertTrue(defaultSnapshot.dimInLowPowerMode)
        XCTAssertEqual(defaultSnapshot.effectiveGlowRadiusPoints(forComboCount: 0), 6.0, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectiveGlowRadiusPoints(forComboCount: 2), 7.8, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectiveGlowRadiusPoints(forComboCount: 10), 10.5, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectiveGlowRadiusPoints(forComboCount: -3), 6.0, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectiveGlowRadiusPoints(forComboCount: 0, isLowPowerMode: true), 3.0, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Soft (combo, eco)")

        let off = BoardGlowFramePresetSnapshot(style: .off, pulseOnCombo: true, dimInLowPowerMode: true)
        XCTAssertFalse(off.isVisible)
        XCTAssertEqual(off.effectiveGlowRadiusPoints(forComboCount: 4, isLowPowerMode: false), 0.0)
        XCTAssertEqual(off.statusLabel, "Off")

        let staticNeon = BoardGlowFramePresetSnapshot(style: .neon, pulseOnCombo: false, dimInLowPowerMode: false)
        XCTAssertEqual(staticNeon.effectiveGlowRadiusPoints(forComboCount: 5, isLowPowerMode: true), 18.0, accuracy: 0.001)
        XCTAssertEqual(staticNeon.statusLabel, "Neon")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardGlowFramePresetController()
        XCTAssertFalse(controller.selectStyle(.soft))
        XCTAssertFalse(controller.setPulseOnCombo(true))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))

        XCTAssertTrue(controller.selectStyle(.aurora))
        XCTAssertTrue(controller.setDimInLowPowerMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Aurora (combo)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setPulseOnCombo(false))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))
        XCTAssertTrue(controller.snapshot.pulseOnCombo)
        XCTAssertFalse(controller.snapshot.dimInLowPowerMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardGlowFramePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_glow_frame_preset.v1"

        let store = UserDefaultsBoardGlowFramePresetStore(userDefaults: defaults, key: key)
        let controller = BoardGlowFramePresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.neon))
        XCTAssertTrue(controller.setPulseOnCombo(false))

        let reloaded = BoardGlowFramePresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .neon)
        XCTAssertFalse(reloaded.snapshot.pulseOnCombo)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardGlowFramePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setPulseOnCombo(true))
        XCTAssertFalse(corrupted.setDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardGlowFramePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardGlowFramePresetStore: BoardGlowFramePresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardGlowFramePresetSnapshot()

            func load() throws -> BoardGlowFramePresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardGlowFramePresetSnapshot) throws {
                throw BoardGlowFramePresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardGlowFramePresetStore()
        let controller = BoardGlowFramePresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.neon))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardGlowFramePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = BoardGlowFramePresetCardView(
            snapshot: BoardGlowFramePresetSnapshot(style: .off, pulseOnCombo: true, dimInLowPowerMode: true)
        )
        XCTAssertEqual(offCard.visualState, .hidden)
        XCTAssertEqual(offCard.comboPulseButtonLabel, "Combo Pulse: Disabled")
        XCTAssertEqual(offCard.ecoDimButtonLabel, "Eco Dim: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board glow frame: Off")
        _ = offCard.body

        let calmCard = BoardGlowFramePresetCardView(
            snapshot: BoardGlowFramePresetSnapshot(style: .soft)
        )
        XCTAssertEqual(calmCard.visualState, .calm)
        XCTAssertEqual(calmCard.comboPulseButtonLabel, "Combo Pulse: On")
        XCTAssertEqual(calmCard.ecoDimButtonLabel, "Eco Dim: On")
        _ = calmCard.body

        var selectedStyle: BoardGlowFrameOption?
        var toggledPulse = false
        var toggledDim = false
        let auroraCard = BoardGlowFramePresetCardView(
            snapshot: BoardGlowFramePresetSnapshot(style: .aurora, pulseOnCombo: true, dimInLowPowerMode: true),
            onSelectStyle: { selectedStyle = $0 },
            onTogglePulseOnCombo: { toggledPulse = true },
            onToggleDimInLowPowerMode: { toggledDim = true }
        )
        XCTAssertEqual(auroraCard.visualState, .radiant)
        XCTAssertEqual(auroraCard.comboPulseButtonLabel, "Combo Pulse: On")
        XCTAssertEqual(auroraCard.ecoDimButtonLabel, "Eco Dim: On")
        XCTAssertTrue(auroraCard.accessibilitySummary.contains("Combo pulse enabled"))
        XCTAssertTrue(auroraCard.accessibilitySummary.contains("Low power dimming enabled"))
        auroraCard.onSelectStyle?(.neon)
        auroraCard.onTogglePulseOnCombo?()
        auroraCard.onToggleDimInLowPowerMode?()
        XCTAssertEqual(selectedStyle, .neon)
        XCTAssertTrue(toggledPulse)
        XCTAssertTrue(toggledDim)
        _ = auroraCard.body

        var didReset = false
        let errorBanner = BoardGlowFramePresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
