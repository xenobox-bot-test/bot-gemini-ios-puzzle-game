import Foundation
import XCTest
@testable import PuzzleGameCore

final class ComboGlowStyleTests: XCTestCase {
    func testModesSnapshotRulesAndFallbacks() {
        XCTAssertEqual(ComboGlowMode.off.glowRadiusPoints, 0.0)
        XCTAssertLessThan(ComboGlowMode.off.glowRadiusPoints, ComboGlowMode.soft.glowRadiusPoints)
        XCTAssertLessThan(ComboGlowMode.soft.glowRadiusPoints, ComboGlowMode.vivid.glowRadiusPoints)
        XCTAssertLessThan(ComboGlowMode.vivid.glowRadiusPoints, ComboGlowMode.electric.glowRadiusPoints)

        let defaultSnapshot = ComboGlowStyleSnapshot()
        XCTAssertEqual(defaultSnapshot.mode, .vivid)
        XCTAssertEqual(defaultSnapshot.minimumComboCount, 3)
        XCTAssertTrue(defaultSnapshot.pulseWithSound)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Vivid (3x+, pulse)")
        XCTAssertFalse(defaultSnapshot.shouldGlow(forComboCount: 2))
        XCTAssertTrue(defaultSnapshot.shouldGlow(forComboCount: 3))

        let fallbackSnapshot = ComboGlowStyleSnapshot(minimumComboCount: 9)
        XCTAssertEqual(fallbackSnapshot.minimumComboCount, ComboGlowStyleSnapshot.defaultMinimumComboCount)

        let offSnapshot = ComboGlowStyleSnapshot(mode: .off, minimumComboCount: 2)
        XCTAssertFalse(offSnapshot.shouldGlow(forComboCount: 10))
        XCTAssertEqual(offSnapshot.statusLabel, "Off")
    }

    func testControllerTransitionsAndBoundaries() {
        let controller = ComboGlowStyleController()
        XCTAssertFalse(controller.selectMode(.vivid))
        XCTAssertFalse(controller.selectMinimumComboCount(3))
        XCTAssertFalse(controller.selectMinimumComboCount(1))
        XCTAssertFalse(controller.setPulseWithSound(true))

        XCTAssertTrue(controller.selectMode(.electric))
        XCTAssertTrue(controller.selectMinimumComboCount(2))
        XCTAssertTrue(controller.shouldGlow(forComboCount: 2))
        XCTAssertTrue(controller.setPulseWithSound(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Electric (2x+)")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "ComboGlowStyleTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.combo_glow_style.v1"

        let store = UserDefaultsComboGlowStyleStore(userDefaults: defaults, key: key)
        let controller = ComboGlowStyleController(store: store)
        XCTAssertTrue(controller.selectMode(.soft))
        XCTAssertTrue(controller.selectMinimumComboCount(5))

        let reloaded = ComboGlowStyleController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.mode, .soft)
        XCTAssertEqual(reloaded.snapshot.minimumComboCount, 5)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"mode":"neon","minimumComboCount":3,"pulseWithSound":true}"#.utf8),
            Data(#"{"mode":"vivid","minimumComboCount":1,"pulseWithSound":true}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = ComboGlowStyleController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectMode(.electric))
            XCTAssertFalse(corrupted.selectMinimumComboCount(4))
            XCTAssertFalse(corrupted.setPulseWithSound(false))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, ComboGlowStyleSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = ComboGlowStyleCardView(
            snapshot: ComboGlowStyleSnapshot(mode: .off)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.accessibilitySummary, "Combo glow style: Off")
        _ = offCard.body

        let glowingCard = ComboGlowStyleCardView(
            snapshot: ComboGlowStyleSnapshot(mode: .soft)
        )
        XCTAssertEqual(glowingCard.visualState, .glowing)
        _ = glowingCard.body

        var selectedMode: ComboGlowMode?
        var selectedCount: Int?
        var toggledPulse = false
        let energizedCard = ComboGlowStyleCardView(
            snapshot: ComboGlowStyleSnapshot(mode: .electric, minimumComboCount: 4, pulseWithSound: true),
            onSelectMode: { selectedMode = $0 },
            onSelectMinimumComboCount: { selectedCount = $0 },
            onTogglePulseWithSound: { toggledPulse = true }
        )
        XCTAssertEqual(energizedCard.visualState, .energized)
        XCTAssertTrue(energizedCard.accessibilitySummary.contains("Pulse synced with sound"))
        energizedCard.onSelectMode?(.soft)
        energizedCard.onSelectMinimumComboCount?(2)
        energizedCard.onTogglePulseWithSound?()
        XCTAssertEqual(selectedMode, .soft)
        XCTAssertEqual(selectedCount, 2)
        XCTAssertTrue(toggledPulse)
        _ = energizedCard.body

        var didReset = false
        let errorBanner = ComboGlowStyleErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveComboGlowStyleStore: ComboGlowStyleStore {
            private(set) var clearCount = 0
            private let snapshot = ComboGlowStyleSnapshot()

            func load() throws -> ComboGlowStyleSnapshot {
                snapshot
            }

            func save(_ snapshot: ComboGlowStyleSnapshot) throws {
                throw ComboGlowStyleError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveComboGlowStyleStore()
        let controller = ComboGlowStyleController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectMode(.electric))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, ComboGlowStyleSnapshot())
    }
}
