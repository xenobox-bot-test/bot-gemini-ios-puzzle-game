import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileSurfaceHaloPresetTests: XCTestCase {
    func testStylesSnapshotAndEffectiveOpacity() {
        XCTAssertEqual(TileSurfaceHaloStyle.off.haloOpacity, 0.0)
        XCTAssertLessThan(TileSurfaceHaloStyle.off.haloOpacity, TileSurfaceHaloStyle.subtle.haloOpacity)
        XCTAssertLessThan(TileSurfaceHaloStyle.subtle.haloOpacity, TileSurfaceHaloStyle.soft.haloOpacity)
        XCTAssertLessThan(TileSurfaceHaloStyle.soft.haloOpacity, TileSurfaceHaloStyle.bright.haloOpacity)

        let defaultSnapshot = TileSurfaceHaloPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .subtle)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertTrue(defaultSnapshot.amplifyOnMerge)
        XCTAssertTrue(defaultSnapshot.softenInReducedMotion)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Subtle (merge-amplify, motion-soften)")
        XCTAssertEqual(defaultSnapshot.effectiveSurfaceHaloOpacity(), 0.06, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveSurfaceHaloOpacity(isMergedTile: true), 0.075, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveSurfaceHaloOpacity(reduceMotion: true), 0.036, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveSurfaceHaloOpacity(isMergedTile: true, reduceMotion: true), 0.045, accuracy: 0.0001)

        let offSnapshot = TileSurfaceHaloPresetSnapshot(style: .off, amplifyOnMerge: true, softenInReducedMotion: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")
        XCTAssertEqual(offSnapshot.effectiveSurfaceHaloOpacity(isMergedTile: true, reduceMotion: true), 0.0)
    }

    func testControllerTransitionsAndDisabledGuards() {
        let controller = TileSurfaceHaloPresetController()
        XCTAssertFalse(controller.selectStyle(.subtle))
        XCTAssertFalse(controller.setAmplifyOnMerge(true))
        XCTAssertFalse(controller.setSoftenInReducedMotion(true))

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setAmplifyOnMerge(false))
        XCTAssertFalse(controller.setSoftenInReducedMotion(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Off")

        XCTAssertTrue(controller.selectStyle(.bright))
        XCTAssertTrue(controller.setAmplifyOnMerge(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Bright (motion-soften)")
        XCTAssertTrue(controller.setSoftenInReducedMotion(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Bright")
        XCTAssertEqual(controller.snapshot.effectiveSurfaceHaloOpacity(isMergedTile: true, reduceMotion: true), 0.24, accuracy: 0.0001)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileSurfaceHaloPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_surface_halo_preset.v1"

        let store = UserDefaultsTileSurfaceHaloPresetStore(userDefaults: defaults, key: key)
        let controller = TileSurfaceHaloPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.soft))
        XCTAssertTrue(controller.setAmplifyOnMerge(false))

        let reloaded = TileSurfaceHaloPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .soft)
        XCTAssertFalse(reloaded.snapshot.amplifyOnMerge)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"style":"ultra","amplifyOnMerge":true,"softenInReducedMotion":true}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = TileSurfaceHaloPresetController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectStyle(.bright))
            XCTAssertFalse(corrupted.setAmplifyOnMerge(true))
            XCTAssertFalse(corrupted.setSoftenInReducedMotion(false))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, TileSurfaceHaloPresetSnapshot())
        }
    }

    func testSaveFailurePreservesPreviousSnapshot() {
        final class FailingSaveStore: TileSurfaceHaloPresetStore {
            func load() throws -> TileSurfaceHaloPresetSnapshot {
                TileSurfaceHaloPresetSnapshot()
            }
            func save(_ snapshot: TileSurfaceHaloPresetSnapshot) throws {
                throw TileSurfaceHaloPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = TileSurfaceHaloPresetController(store: FailingSaveStore())
        XCTAssertFalse(controller.selectStyle(.bright))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileSurfaceHaloPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = TileSurfaceHaloPresetCardView(
            snapshot: TileSurfaceHaloPresetSnapshot(style: .off, amplifyOnMerge: true, softenInReducedMotion: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Merge Amplify: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Motion Soften: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile surface halo: Off")
        _ = offCard.body

        let gentleCard = TileSurfaceHaloPresetCardView(
            snapshot: TileSurfaceHaloPresetSnapshot(style: .subtle, amplifyOnMerge: true, softenInReducedMotion: false)
        )
        XCTAssertEqual(gentleCard.visualState, .gentle)
        XCTAssertEqual(gentleCard.firstToggleButtonLabel, "Merge Amplify: On")
        XCTAssertEqual(gentleCard.secondToggleButtonLabel, "Motion Soften: Off")
        _ = gentleCard.body

        var selectedStyle: TileSurfaceHaloStyle?
        var toggledMerge = false
        var toggledMotion = false
        let radiantCard = TileSurfaceHaloPresetCardView(
            snapshot: TileSurfaceHaloPresetSnapshot(style: .bright, amplifyOnMerge: true, softenInReducedMotion: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleAmplifyOnMerge: { toggledMerge = true },
            onToggleSoftenInReducedMotion: { toggledMotion = true }
        )
        XCTAssertEqual(radiantCard.visualState, .radiant)
        XCTAssertTrue(radiantCard.accessibilitySummary.contains("Merge amplify enabled"))
        XCTAssertTrue(radiantCard.accessibilitySummary.contains("Motion soften enabled"))
        radiantCard.onSelectStyle?(.soft)
        radiantCard.onToggleAmplifyOnMerge?()
        radiantCard.onToggleSoftenInReducedMotion?()
        XCTAssertEqual(selectedStyle, .soft)
        XCTAssertTrue(toggledMerge)
        XCTAssertTrue(toggledMotion)
        _ = radiantCard.body

        var didReset = false
        let errorBanner = TileSurfaceHaloPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
