import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileTopSheenPresetTests: XCTestCase {
    func testStylesSnapshotAndEffectiveOpacity() {
        XCTAssertEqual(TileTopSheenStyle.off.sheenOpacity, 0.0)
        XCTAssertLessThan(TileTopSheenStyle.off.sheenOpacity, TileTopSheenStyle.delicate.sheenOpacity)
        XCTAssertLessThan(TileTopSheenStyle.delicate.sheenOpacity, TileTopSheenStyle.glossy.sheenOpacity)
        XCTAssertLessThan(TileTopSheenStyle.glossy.sheenOpacity, TileTopSheenStyle.crisp.sheenOpacity)

        let defaultSnapshot = TileTopSheenPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .delicate)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertTrue(defaultSnapshot.tiltWithDeviceAngle)
        XCTAssertTrue(defaultSnapshot.softenInDarkMode)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Delicate (angle-tilt, dark-soften)")
        XCTAssertEqual(defaultSnapshot.effectiveTopSheenOpacity(), 0.06, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveTopSheenOpacity(isTilted: true), 0.072, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveTopSheenOpacity(isDarkMode: true), 0.039, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveTopSheenOpacity(isTilted: true, isDarkMode: true), 0.0468, accuracy: 0.0001)

        let offSnapshot = TileTopSheenPresetSnapshot(style: .off, tiltWithDeviceAngle: true, softenInDarkMode: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")
        XCTAssertEqual(offSnapshot.effectiveTopSheenOpacity(isTilted: true, isDarkMode: true), 0.0)
    }

    func testControllerTransitionsAndDisabledGuards() {
        let controller = TileTopSheenPresetController()
        XCTAssertFalse(controller.selectStyle(.delicate))
        XCTAssertFalse(controller.setTiltWithDeviceAngle(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setTiltWithDeviceAngle(false))
        XCTAssertFalse(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Off")

        XCTAssertTrue(controller.selectStyle(.crisp))
        XCTAssertTrue(controller.setTiltWithDeviceAngle(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Crisp (dark-soften)")
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Crisp")
        XCTAssertEqual(controller.snapshot.effectiveTopSheenOpacity(isTilted: true, isDarkMode: true), 0.24, accuracy: 0.0001)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileTopSheenPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_top_sheen_preset.v1"

        let store = UserDefaultsTileTopSheenPresetStore(userDefaults: defaults, key: key)
        let controller = TileTopSheenPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.glossy))
        XCTAssertTrue(controller.setTiltWithDeviceAngle(false))

        let reloaded = TileTopSheenPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .glossy)
        XCTAssertFalse(reloaded.snapshot.tiltWithDeviceAngle)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"style":"ultra","tiltWithDeviceAngle":true,"softenInDarkMode":true}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = TileTopSheenPresetController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectStyle(.crisp))
            XCTAssertFalse(corrupted.setTiltWithDeviceAngle(true))
            XCTAssertFalse(corrupted.setSoftenInDarkMode(false))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, TileTopSheenPresetSnapshot())
        }
    }

    func testSaveFailurePreservesPreviousSnapshot() {
        final class FailingSaveStore: TileTopSheenPresetStore {
            func load() throws -> TileTopSheenPresetSnapshot {
                TileTopSheenPresetSnapshot()
            }
            func save(_ snapshot: TileTopSheenPresetSnapshot) throws {
                throw TileTopSheenPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = TileTopSheenPresetController(store: FailingSaveStore())
        XCTAssertFalse(controller.selectStyle(.crisp))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileTopSheenPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = TileTopSheenPresetCardView(
            snapshot: TileTopSheenPresetSnapshot(style: .off, tiltWithDeviceAngle: true, softenInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Angle Tilt: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Dark Soften: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile top sheen: Off")
        _ = offCard.body

        let gentleCard = TileTopSheenPresetCardView(
            snapshot: TileTopSheenPresetSnapshot(style: .delicate, tiltWithDeviceAngle: true, softenInDarkMode: false)
        )
        XCTAssertEqual(gentleCard.visualState, .gentle)
        XCTAssertEqual(gentleCard.firstToggleButtonLabel, "Angle Tilt: On")
        XCTAssertEqual(gentleCard.secondToggleButtonLabel, "Dark Soften: Off")
        _ = gentleCard.body

        var selectedStyle: TileTopSheenStyle?
        var toggledTilt = false
        var toggledDark = false
        let polishedCard = TileTopSheenPresetCardView(
            snapshot: TileTopSheenPresetSnapshot(style: .crisp, tiltWithDeviceAngle: true, softenInDarkMode: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleTiltWithDeviceAngle: { toggledTilt = true },
            onToggleSoftenInDarkMode: { toggledDark = true }
        )
        XCTAssertEqual(polishedCard.visualState, .polished)
        XCTAssertTrue(polishedCard.accessibilitySummary.contains("Angle tilt enabled"))
        XCTAssertTrue(polishedCard.accessibilitySummary.contains("Dark soften enabled"))
        polishedCard.onSelectStyle?(.glossy)
        polishedCard.onToggleTiltWithDeviceAngle?()
        polishedCard.onToggleSoftenInDarkMode?()
        XCTAssertEqual(selectedStyle, .glossy)
        XCTAssertTrue(toggledTilt)
        XCTAssertTrue(toggledDark)
        _ = polishedCard.body

        var didReset = false
        let errorBanner = TileTopSheenPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
