import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileRightTintPresetTests: XCTestCase {
    func testStylesSnapshotAndEffectiveOpacity() {
        XCTAssertEqual(TileRightTintStyle.off.tintOpacity, 0.0)
        XCTAssertLessThan(TileRightTintStyle.off.tintOpacity, TileRightTintStyle.whisper.tintOpacity)
        XCTAssertLessThan(TileRightTintStyle.whisper.tintOpacity, TileRightTintStyle.cool.tintOpacity)
        XCTAssertLessThan(TileRightTintStyle.cool.tintOpacity, TileRightTintStyle.warm.tintOpacity)

        let defaultSnapshot = TileRightTintPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .whisper)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertTrue(defaultSnapshot.softenInDarkMode)
        XCTAssertTrue(defaultSnapshot.matchAccentColor)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Whisper (dark-soften, accent-match)")
        XCTAssertEqual(defaultSnapshot.effectiveRightTintOpacity(), 0.05, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveRightTintOpacity(isDarkMode: true), 0.0325, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveRightTintOpacity(hasAccent: true), 0.0575, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveRightTintOpacity(isDarkMode: true, hasAccent: true), 0.037375, accuracy: 0.0001)

        let offSnapshot = TileRightTintPresetSnapshot(style: .off, softenInDarkMode: true, matchAccentColor: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")
        XCTAssertEqual(offSnapshot.effectiveRightTintOpacity(isDarkMode: true, hasAccent: true), 0.0)
    }

    func testControllerTransitionsAndDisabledGuards() {
        let controller = TileRightTintPresetController()
        XCTAssertFalse(controller.selectStyle(.whisper))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertFalse(controller.setMatchAccentColor(true))

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setSoftenInDarkMode(false))
        XCTAssertFalse(controller.setMatchAccentColor(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Off")

        XCTAssertTrue(controller.selectStyle(.warm))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Warm (accent-match)")
        XCTAssertTrue(controller.setMatchAccentColor(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Warm")
        XCTAssertEqual(controller.snapshot.effectiveRightTintOpacity(isDarkMode: true, hasAccent: true), 0.22, accuracy: 0.0001)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileRightTintPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_right_tint_preset.v1"

        let store = UserDefaultsTileRightTintPresetStore(userDefaults: defaults, key: key)
        let controller = TileRightTintPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.cool))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))

        let reloaded = TileRightTintPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .cool)
        XCTAssertFalse(reloaded.snapshot.softenInDarkMode)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"style":"ultra","softenInDarkMode":true,"matchAccentColor":true}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = TileRightTintPresetController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectStyle(.warm))
            XCTAssertFalse(corrupted.setSoftenInDarkMode(true))
            XCTAssertFalse(corrupted.setMatchAccentColor(false))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, TileRightTintPresetSnapshot())
        }
    }

    func testSaveFailurePreservesPreviousSnapshot() {
        final class FailingSaveStore: TileRightTintPresetStore {
            func load() throws -> TileRightTintPresetSnapshot {
                TileRightTintPresetSnapshot()
            }
            func save(_ snapshot: TileRightTintPresetSnapshot) throws {
                throw TileRightTintPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = TileRightTintPresetController(store: FailingSaveStore())
        XCTAssertFalse(controller.selectStyle(.warm))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileRightTintPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = TileRightTintPresetCardView(
            snapshot: TileRightTintPresetSnapshot(style: .off, softenInDarkMode: true, matchAccentColor: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Dark Soften: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Accent Match: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile right tint: Off")
        _ = offCard.body

        let lightCard = TileRightTintPresetCardView(
            snapshot: TileRightTintPresetSnapshot(style: .whisper, softenInDarkMode: true, matchAccentColor: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Dark Soften: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Accent Match: Off")
        _ = lightCard.body

        var selectedStyle: TileRightTintStyle?
        var toggledDark = false
        var toggledAccent = false
        let warmCard = TileRightTintPresetCardView(
            snapshot: TileRightTintPresetSnapshot(style: .warm, softenInDarkMode: true, matchAccentColor: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleSoftenInDarkMode: { toggledDark = true },
            onToggleMatchAccentColor: { toggledAccent = true }
        )
        XCTAssertEqual(warmCard.visualState, .warm)
        XCTAssertTrue(warmCard.accessibilitySummary.contains("Dark soften enabled"))
        XCTAssertTrue(warmCard.accessibilitySummary.contains("Accent match enabled"))
        warmCard.onSelectStyle?(.cool)
        warmCard.onToggleSoftenInDarkMode?()
        warmCard.onToggleMatchAccentColor?()
        XCTAssertEqual(selectedStyle, .cool)
        XCTAssertTrue(toggledDark)
        XCTAssertTrue(toggledAccent)
        _ = warmCard.body

        var didReset = false
        let errorBanner = TileRightTintPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
