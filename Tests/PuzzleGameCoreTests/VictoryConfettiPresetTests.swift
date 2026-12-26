import Foundation
import XCTest
@testable import PuzzleGameCore

final class VictoryConfettiPresetTests: XCTestCase {
    func testSnapshotParticleCountsGuardsAndStatusLabels() {
        let defaultSnapshot = VictoryConfettiPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .classic)
        XCTAssertTrue(defaultSnapshot.reduceInLowPowerMode)
        XCTAssertTrue(defaultSnapshot.respectReduceMotion)
        XCTAssertEqual(defaultSnapshot.effectiveParticleCount(), 40)
        XCTAssertEqual(defaultSnapshot.effectiveParticleCount(isLowPowerMode: true), 20)
        XCTAssertEqual(defaultSnapshot.effectiveParticleCount(isReduceMotionEnabled: true), 0)
        XCTAssertEqual(defaultSnapshot.effectiveParticleCount(isLowPowerMode: true, isReduceMotionEnabled: true), 0)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Classic (eco, motion-safe)")

        let off = VictoryConfettiPresetSnapshot(style: .off, reduceInLowPowerMode: true, respectReduceMotion: true)
        XCTAssertFalse(off.isEnabled)
        XCTAssertEqual(off.effectiveParticleCount(), 0)
        XCTAssertEqual(off.statusLabel, "Off")

        let unrestrictedBurst = VictoryConfettiPresetSnapshot(style: .burst, reduceInLowPowerMode: false, respectReduceMotion: false)
        XCTAssertEqual(unrestrictedBurst.effectiveParticleCount(isLowPowerMode: true, isReduceMotionEnabled: true), 80)
        XCTAssertEqual(unrestrictedBurst.statusLabel, "Burst")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = VictoryConfettiPresetController()
        XCTAssertFalse(controller.selectStyle(.classic))
        XCTAssertFalse(controller.setReduceInLowPowerMode(true))
        XCTAssertFalse(controller.setRespectReduceMotion(true))

        XCTAssertTrue(controller.selectStyle(.gold))
        XCTAssertTrue(controller.setRespectReduceMotion(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Gold (eco)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setReduceInLowPowerMode(false))
        XCTAssertFalse(controller.setRespectReduceMotion(true))
        XCTAssertTrue(controller.snapshot.reduceInLowPowerMode)
        XCTAssertFalse(controller.snapshot.respectReduceMotion)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "VictoryConfettiPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.victory_confetti_preset.v1"

        let store = UserDefaultsVictoryConfettiPresetStore(userDefaults: defaults, key: key)
        let controller = VictoryConfettiPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.burst))
        XCTAssertTrue(controller.setReduceInLowPowerMode(false))

        let reloaded = VictoryConfettiPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .burst)
        XCTAssertFalse(reloaded.snapshot.reduceInLowPowerMode)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = VictoryConfettiPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setReduceInLowPowerMode(true))
        XCTAssertFalse(corrupted.setRespectReduceMotion(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, VictoryConfettiPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveVictoryConfettiPresetStore: VictoryConfettiPresetStore {
            private(set) var clearCount = 0
            private let snapshot = VictoryConfettiPresetSnapshot()

            func load() throws -> VictoryConfettiPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: VictoryConfettiPresetSnapshot) throws {
                throw VictoryConfettiPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveVictoryConfettiPresetStore()
        let controller = VictoryConfettiPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.gold))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, VictoryConfettiPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = VictoryConfettiPresetCardView(
            snapshot: VictoryConfettiPresetSnapshot(style: .off, reduceInLowPowerMode: true, respectReduceMotion: true)
        )
        XCTAssertEqual(offCard.visualState, .disabled)
        XCTAssertEqual(offCard.ecoModeButtonLabel, "Eco Mode: Disabled")
        XCTAssertEqual(offCard.motionSafeButtonLabel, "Motion Safe: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Victory confetti: Off")
        _ = offCard.body

        let classicCard = VictoryConfettiPresetCardView(
            snapshot: VictoryConfettiPresetSnapshot(style: .classic)
        )
        XCTAssertEqual(classicCard.visualState, .festive)
        XCTAssertEqual(classicCard.ecoModeButtonLabel, "Eco Mode: On")
        XCTAssertEqual(classicCard.motionSafeButtonLabel, "Motion Safe: On")
        _ = classicCard.body

        var selectedStyle: VictoryConfettiOption?
        var toggledEco = false
        var toggledMotion = false
        let goldCard = VictoryConfettiPresetCardView(
            snapshot: VictoryConfettiPresetSnapshot(style: .gold, reduceInLowPowerMode: true, respectReduceMotion: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleReduceInLowPowerMode: { toggledEco = true },
            onToggleRespectReduceMotion: { toggledMotion = true }
        )
        XCTAssertEqual(goldCard.visualState, .grand)
        XCTAssertEqual(goldCard.ecoModeButtonLabel, "Eco Mode: On")
        XCTAssertEqual(goldCard.motionSafeButtonLabel, "Motion Safe: On")
        XCTAssertTrue(goldCard.accessibilitySummary.contains("Low power reduction enabled"))
        XCTAssertTrue(goldCard.accessibilitySummary.contains("Reduce motion respected"))
        goldCard.onSelectStyle?(.burst)
        goldCard.onToggleReduceInLowPowerMode?()
        goldCard.onToggleRespectReduceMotion?()
        XCTAssertEqual(selectedStyle, .burst)
        XCTAssertTrue(toggledEco)
        XCTAssertTrue(toggledMotion)
        _ = goldCard.body

        var didReset = false
        let errorBanner = VictoryConfettiPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
