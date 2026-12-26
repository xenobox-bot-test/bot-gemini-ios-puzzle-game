import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileBorderGlowPresetTests: XCTestCase {
    func testSnapshotBlurGuardsAndStatusLabels() {
        let defaultSnapshot = TileBorderGlowPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.level, .soft)
        XCTAssertTrue(defaultSnapshot.onlyHighValueTiles)
        XCTAssertFalse(defaultSnapshot.pulseOnMerge)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.effectiveBlurRadius(isHighValueTile: true, isMerging: false), 3.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveBlurRadius(isHighValueTile: false, isMerging: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Soft (high-tiles-only)")

        let off = TileBorderGlowPresetSnapshot(
            level: .off,
            onlyHighValueTiles: true,
            pulseOnMerge: true
        )
        XCTAssertFalse(off.isEnabled)
        XCTAssertEqual(off.effectiveBlurRadius(isHighValueTile: true, isMerging: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(off.statusLabel, "Off")

        let radiant = TileBorderGlowPresetSnapshot(
            level: .radiant,
            onlyHighValueTiles: false,
            pulseOnMerge: true
        )
        XCTAssertEqual(radiant.effectiveBlurRadius(isHighValueTile: false, isMerging: false), 10.0, accuracy: 0.0001)
        XCTAssertEqual(radiant.effectiveBlurRadius(isHighValueTile: false, isMerging: true), 14.0, accuracy: 0.0001)
        XCTAssertEqual(radiant.statusLabel, "Radiant (merge-pulse)")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = TileBorderGlowPresetController()
        XCTAssertFalse(controller.selectLevel(.soft))
        XCTAssertFalse(controller.setOnlyHighValueTiles(true))
        XCTAssertFalse(controller.setPulseOnMerge(false))

        XCTAssertTrue(controller.selectLevel(.vibrant))
        XCTAssertTrue(controller.setPulseOnMerge(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Vibrant (high-tiles-only, merge-pulse)")

        XCTAssertTrue(controller.selectLevel(.off))
        XCTAssertFalse(controller.setOnlyHighValueTiles(false))
        XCTAssertFalse(controller.setPulseOnMerge(false))
        XCTAssertTrue(controller.snapshot.onlyHighValueTiles)
        XCTAssertTrue(controller.snapshot.pulseOnMerge)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileBorderGlowPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_border_glow_preset.v1"

        let store = UserDefaultsTileBorderGlowPresetStore(userDefaults: defaults, key: key)
        let controller = TileBorderGlowPresetController(store: store)
        XCTAssertTrue(controller.selectLevel(.radiant))
        XCTAssertTrue(controller.setOnlyHighValueTiles(false))

        let reloaded = TileBorderGlowPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.level, .radiant)
        XCTAssertFalse(reloaded.snapshot.onlyHighValueTiles)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = TileBorderGlowPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectLevel(.off))
        XCTAssertFalse(corrupted.setOnlyHighValueTiles(true))
        XCTAssertFalse(corrupted.setPulseOnMerge(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileBorderGlowPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTileBorderGlowPresetStore: TileBorderGlowPresetStore {
            private(set) var clearCount = 0
            private let snapshot = TileBorderGlowPresetSnapshot()

            func load() throws -> TileBorderGlowPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TileBorderGlowPresetSnapshot) throws {
                throw TileBorderGlowPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTileBorderGlowPresetStore()
        let controller = TileBorderGlowPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectLevel(.vibrant))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TileBorderGlowPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = TileBorderGlowPresetCardView(
            snapshot: TileBorderGlowPresetSnapshot(level: .off, onlyHighValueTiles: true, pulseOnMerge: true)
        )
        XCTAssertEqual(offCard.visualState, .inactive)
        XCTAssertEqual(offCard.highValueOnlyButtonLabel, "High Tiles Only: Disabled")
        XCTAssertEqual(offCard.mergePulseButtonLabel, "Merge Pulse: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile border glow: Off")
        _ = offCard.body

        let softCard = TileBorderGlowPresetCardView(
            snapshot: TileBorderGlowPresetSnapshot(level: .soft, onlyHighValueTiles: true, pulseOnMerge: false)
        )
        XCTAssertEqual(softCard.visualState, .subtle)
        XCTAssertEqual(softCard.highValueOnlyButtonLabel, "High Tiles Only: On")
        XCTAssertEqual(softCard.mergePulseButtonLabel, "Merge Pulse: Off")
        _ = softCard.body

        var selectedLevel: TileBorderGlowLevel?
        var toggledHighOnly = false
        var toggledPulse = false
        let radiantCard = TileBorderGlowPresetCardView(
            snapshot: TileBorderGlowPresetSnapshot(level: .radiant, onlyHighValueTiles: true, pulseOnMerge: true),
            onSelectLevel: { selectedLevel = $0 },
            onToggleOnlyHighValueTiles: { toggledHighOnly = true },
            onTogglePulseOnMerge: { toggledPulse = true }
        )
        XCTAssertEqual(radiantCard.visualState, .luminous)
        XCTAssertEqual(radiantCard.highValueOnlyButtonLabel, "High Tiles Only: On")
        XCTAssertEqual(radiantCard.mergePulseButtonLabel, "Merge Pulse: On")
        XCTAssertTrue(radiantCard.accessibilitySummary.contains("Applied to high-value tiles only"))
        XCTAssertTrue(radiantCard.accessibilitySummary.contains("Pulses on merge"))
        radiantCard.onSelectLevel?(.vibrant)
        radiantCard.onToggleOnlyHighValueTiles?()
        radiantCard.onTogglePulseOnMerge?()
        XCTAssertEqual(selectedLevel, .vibrant)
        XCTAssertTrue(toggledHighOnly)
        XCTAssertTrue(toggledPulse)
        _ = radiantCard.body

        var didReset = false
        let errorBanner = TileBorderGlowPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
