import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardCenterTintPresetTests: XCTestCase {
    func testStylesSnapshotAndEffectiveOpacity() {
        XCTAssertEqual(BoardCenterTintStyle.off.tintOpacity, 0.0)
        XCTAssertLessThan(BoardCenterTintStyle.off.tintOpacity, BoardCenterTintStyle.whisper.tintOpacity)
        XCTAssertLessThan(BoardCenterTintStyle.whisper.tintOpacity, BoardCenterTintStyle.cool.tintOpacity)
        XCTAssertLessThan(BoardCenterTintStyle.cool.tintOpacity, BoardCenterTintStyle.warm.tintOpacity)

        let defaultSnapshot = BoardCenterTintPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .whisper)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertTrue(defaultSnapshot.softenInDarkMode)
        XCTAssertTrue(defaultSnapshot.matchAccentColor)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Whisper (dark-soften, accent-match)")
        XCTAssertEqual(defaultSnapshot.effectiveCenterTintOpacity(), 0.05, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveCenterTintOpacity(isDarkMode: true), 0.0325, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveCenterTintOpacity(hasAccent: true), 0.0575, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveCenterTintOpacity(isDarkMode: true, hasAccent: true), 0.037375, accuracy: 0.0001)

        let offSnapshot = BoardCenterTintPresetSnapshot(style: .off, softenInDarkMode: true, matchAccentColor: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")
        XCTAssertEqual(offSnapshot.effectiveCenterTintOpacity(isDarkMode: true, hasAccent: true), 0.0)
    }

    func testControllerTransitionsAndDisabledGuards() {
        let controller = BoardCenterTintPresetController()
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
        XCTAssertEqual(controller.snapshot.effectiveCenterTintOpacity(isDarkMode: true, hasAccent: true), 0.22, accuracy: 0.0001)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardCenterTintPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_center_tint_preset.v1"

        let store = UserDefaultsBoardCenterTintPresetStore(userDefaults: defaults, key: key)
        let controller = BoardCenterTintPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.cool))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))

        let reloaded = BoardCenterTintPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .cool)
        XCTAssertFalse(reloaded.snapshot.softenInDarkMode)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"style":"ultra","softenInDarkMode":true,"matchAccentColor":true}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = BoardCenterTintPresetController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectStyle(.warm))
            XCTAssertFalse(corrupted.setSoftenInDarkMode(true))
            XCTAssertFalse(corrupted.setMatchAccentColor(false))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, BoardCenterTintPresetSnapshot())
        }
    }

    func testSaveFailurePreservesPreviousSnapshot() {
        final class FailingSaveStore: BoardCenterTintPresetStore {
            func load() throws -> BoardCenterTintPresetSnapshot {
                BoardCenterTintPresetSnapshot()
            }
            func save(_ snapshot: BoardCenterTintPresetSnapshot) throws {
                throw BoardCenterTintPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = BoardCenterTintPresetController(store: FailingSaveStore())
        XCTAssertFalse(controller.selectStyle(.warm))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardCenterTintPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = BoardCenterTintPresetCardView(
            snapshot: BoardCenterTintPresetSnapshot(style: .off, softenInDarkMode: true, matchAccentColor: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Dark Soften: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Accent Match: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board center tint: Off")
        _ = offCard.body

        let lightCard = BoardCenterTintPresetCardView(
            snapshot: BoardCenterTintPresetSnapshot(style: .whisper, softenInDarkMode: true, matchAccentColor: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Dark Soften: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Accent Match: Off")
        _ = lightCard.body

        var selectedStyle: BoardCenterTintStyle?
        var toggledDark = false
        var toggledAccent = false
        let warmCard = BoardCenterTintPresetCardView(
            snapshot: BoardCenterTintPresetSnapshot(style: .warm, softenInDarkMode: true, matchAccentColor: true),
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
        let errorBanner = BoardCenterTintPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
