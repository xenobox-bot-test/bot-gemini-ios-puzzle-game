import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardEdgeSheenPresetTests: XCTestCase {
    func testStylesSnapshotAndEffectiveOpacity() {
        XCTAssertEqual(BoardEdgeSheenStyle.off.sheenOpacity, 0.0)
        XCTAssertLessThan(BoardEdgeSheenStyle.off.sheenOpacity, BoardEdgeSheenStyle.subtle.sheenOpacity)
        XCTAssertLessThan(BoardEdgeSheenStyle.subtle.sheenOpacity, BoardEdgeSheenStyle.satin.sheenOpacity)
        XCTAssertLessThan(BoardEdgeSheenStyle.satin.sheenOpacity, BoardEdgeSheenStyle.bright.sheenOpacity)

        let defaultSnapshot = BoardEdgeSheenPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .subtle)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertTrue(defaultSnapshot.softenInDarkMode)
        XCTAssertTrue(defaultSnapshot.boostOnCombo)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Subtle (dark-soften, combo-boost)")
        XCTAssertEqual(defaultSnapshot.effectiveEdgeSheenOpacity(), 0.06, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveEdgeSheenOpacity(isDarkMode: true), 0.039, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveEdgeSheenOpacity(comboCount: 3), 0.072, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveEdgeSheenOpacity(isDarkMode: true, comboCount: 4), 0.0468, accuracy: 0.0001)

        let offSnapshot = BoardEdgeSheenPresetSnapshot(style: .off, softenInDarkMode: true, boostOnCombo: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")
        XCTAssertEqual(offSnapshot.effectiveEdgeSheenOpacity(isDarkMode: true, comboCount: 5), 0.0)
    }

    func testControllerTransitionsAndDisabledGuards() {
        let controller = BoardEdgeSheenPresetController()
        XCTAssertFalse(controller.selectStyle(.subtle))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertFalse(controller.setBoostOnCombo(true))

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setSoftenInDarkMode(false))
        XCTAssertFalse(controller.setBoostOnCombo(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Off")

        XCTAssertTrue(controller.selectStyle(.bright))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Bright (combo-boost)")
        XCTAssertTrue(controller.setBoostOnCombo(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Bright")
        XCTAssertEqual(controller.snapshot.effectiveEdgeSheenOpacity(isDarkMode: true, comboCount: 5), 0.24, accuracy: 0.0001)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardEdgeSheenPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_edge_sheen_preset.v1"

        let store = UserDefaultsBoardEdgeSheenPresetStore(userDefaults: defaults, key: key)
        let controller = BoardEdgeSheenPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.satin))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))

        let reloaded = BoardEdgeSheenPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .satin)
        XCTAssertFalse(reloaded.snapshot.softenInDarkMode)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"style":"ultra","softenInDarkMode":true,"boostOnCombo":true}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = BoardEdgeSheenPresetController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectStyle(.bright))
            XCTAssertFalse(corrupted.setSoftenInDarkMode(true))
            XCTAssertFalse(corrupted.setBoostOnCombo(false))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, BoardEdgeSheenPresetSnapshot())
        }
    }

    func testSaveFailurePreservesPreviousSnapshot() {
        final class FailingSaveStore: BoardEdgeSheenPresetStore {
            func load() throws -> BoardEdgeSheenPresetSnapshot {
                BoardEdgeSheenPresetSnapshot()
            }
            func save(_ snapshot: BoardEdgeSheenPresetSnapshot) throws {
                throw BoardEdgeSheenPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = BoardEdgeSheenPresetController(store: FailingSaveStore())
        XCTAssertFalse(controller.selectStyle(.bright))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardEdgeSheenPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = BoardEdgeSheenPresetCardView(
            snapshot: BoardEdgeSheenPresetSnapshot(style: .off, softenInDarkMode: true, boostOnCombo: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Dark Soften: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Combo Boost: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board edge sheen: Off")
        _ = offCard.body

        let gentleCard = BoardEdgeSheenPresetCardView(
            snapshot: BoardEdgeSheenPresetSnapshot(style: .subtle, softenInDarkMode: true, boostOnCombo: false)
        )
        XCTAssertEqual(gentleCard.visualState, .gentle)
        XCTAssertEqual(gentleCard.firstToggleButtonLabel, "Dark Soften: On")
        XCTAssertEqual(gentleCard.secondToggleButtonLabel, "Combo Boost: Off")
        _ = gentleCard.body

        var selectedStyle: BoardEdgeSheenStyle?
        var toggledDark = false
        var toggledCombo = false
        let vibrantCard = BoardEdgeSheenPresetCardView(
            snapshot: BoardEdgeSheenPresetSnapshot(style: .bright, softenInDarkMode: true, boostOnCombo: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleSoftenInDarkMode: { toggledDark = true },
            onToggleBoostOnCombo: { toggledCombo = true }
        )
        XCTAssertEqual(vibrantCard.visualState, .vibrant)
        XCTAssertTrue(vibrantCard.accessibilitySummary.contains("Dark soften enabled"))
        XCTAssertTrue(vibrantCard.accessibilitySummary.contains("Combo boost enabled"))
        vibrantCard.onSelectStyle?(.satin)
        vibrantCard.onToggleSoftenInDarkMode?()
        vibrantCard.onToggleBoostOnCombo?()
        XCTAssertEqual(selectedStyle, .satin)
        XCTAssertTrue(toggledDark)
        XCTAssertTrue(toggledCombo)
        _ = vibrantCard.body

        var didReset = false
        let errorBanner = BoardEdgeSheenPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
