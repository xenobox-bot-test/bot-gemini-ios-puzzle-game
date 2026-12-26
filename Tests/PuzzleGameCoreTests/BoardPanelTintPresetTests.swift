import XCTest
@testable import PuzzleGameCore

final class BoardPanelTintPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = BoardPanelTintPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .subtle)
        XCTAssertEqual(defaultSnapshot.effectiveTintOpacity(), 0.08, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveTintOpacity(isExpanded: true), 0.088, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveTintOpacity(isDarkMode: true), 0.052, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Subtle (theme, dark-soft)")

        let offSnapshot = BoardPanelTintPresetSnapshot(
            style: .off,
            matchBoardTheme: true,
            softenInDarkMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveTintOpacity(isExpanded: true, isDarkMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = BoardPanelTintPresetSnapshot(
            style: .cool,
            matchBoardTheme: false,
            softenInDarkMode: false
        )
        XCTAssertEqual(maxPlain.effectiveTintOpacity(isExpanded: true, isDarkMode: true), 0.24, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Cool")

        let maxScaled = BoardPanelTintPresetSnapshot(
            style: .cool,
            matchBoardTheme: true,
            softenInDarkMode: false
        )
        let scaledValue = maxScaled.effectiveTintOpacity(isExpanded: true)
        XCTAssertEqual(scaledValue, 0.264, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardPanelTintPresetController()
        XCTAssertFalse(controller.selectStyle(.subtle))
        XCTAssertFalse(controller.setMatchBoardTheme(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.warm))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Warm (theme)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setMatchBoardTheme(false))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertTrue(controller.snapshot.matchBoardTheme)
        XCTAssertFalse(controller.snapshot.softenInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardPanelTintPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_panel_tint_preset.v1"
        let store = UserDefaultsBoardPanelTintPresetStore(userDefaults: defaults, key: key)
        let controller = BoardPanelTintPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.cool))
        XCTAssertTrue(controller.setMatchBoardTheme(false))
        let reloaded = BoardPanelTintPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.board_panel_tint_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardPanelTintPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setMatchBoardTheme(true))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardPanelTintPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardPanelTintPresetStore {
            func load() throws -> BoardPanelTintPresetSnapshot {
                BoardPanelTintPresetSnapshot()
            }
            func save(_ snapshot: BoardPanelTintPresetSnapshot) throws {
                throw BoardPanelTintPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = BoardPanelTintPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.cool))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardPanelTintPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardPanelTintPresetCardView(
            snapshot: BoardPanelTintPresetSnapshot(style: .off, matchBoardTheme: true, softenInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Theme Match: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board panel tint: Off")
        _ = offCard.body

        let lightCard = BoardPanelTintPresetCardView(
            snapshot: BoardPanelTintPresetSnapshot(style: .subtle, matchBoardTheme: true, softenInDarkMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Theme Match: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Dark Soft: Off")
        _ = lightCard.body

        var selected: BoardPanelTintStyle?
        let pronouncedCard = BoardPanelTintPresetCardView(
            snapshot: BoardPanelTintPresetSnapshot(style: .cool, matchBoardTheme: false, softenInDarkMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.warm)
        XCTAssertEqual(selected, .warm)
        _ = pronouncedCard.body

        var didReset = false
        let banner = BoardPanelTintPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
