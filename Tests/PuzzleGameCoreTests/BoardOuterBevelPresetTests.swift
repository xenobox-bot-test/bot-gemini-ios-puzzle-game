import XCTest
@testable import PuzzleGameCore

final class BoardOuterBevelPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = BoardOuterBevelPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .thin)
        XCTAssertEqual(defaultSnapshot.effectiveBevelWidth(), 1.5, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveBevelWidth(isFocusMode: true), 1.8, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveBevelWidth(isDarkMode: true), 0.975, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Thin (focus-boost, dark-soft)")

        let offSnapshot = BoardOuterBevelPresetSnapshot(style: .off, emphasizeInFocusMode: true, softenInDarkMode: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveBevelWidth(isFocusMode: true, isDarkMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = BoardOuterBevelPresetSnapshot(style: .deep, emphasizeInFocusMode: false, softenInDarkMode: false)
        XCTAssertEqual(maxPlain.effectiveBevelWidth(isFocusMode: true, isDarkMode: true), 4.5, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Deep")

        let maxScaled = BoardOuterBevelPresetSnapshot(style: .deep, emphasizeInFocusMode: true, softenInDarkMode: false)
        let scaledValue = maxScaled.effectiveBevelWidth(isFocusMode: true)
        XCTAssertEqual(scaledValue, 5.4, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 8.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardOuterBevelPresetController()
        XCTAssertFalse(controller.selectStyle(.thin))
        XCTAssertFalse(controller.setEmphasizeInFocusMode(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.medium))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Medium (focus-boost)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setEmphasizeInFocusMode(false))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertTrue(controller.snapshot.emphasizeInFocusMode)
        XCTAssertFalse(controller.snapshot.softenInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardOuterBevelPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_outer_bevel_preset.v1"
        let store = UserDefaultsBoardOuterBevelPresetStore(userDefaults: defaults, key: key)
        let controller = BoardOuterBevelPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.deep))
        XCTAssertTrue(controller.setEmphasizeInFocusMode(false))
        let reloaded = BoardOuterBevelPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.board_outer_bevel_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardOuterBevelPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setEmphasizeInFocusMode(true))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardOuterBevelPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardOuterBevelPresetStore {
            func load() throws -> BoardOuterBevelPresetSnapshot { BoardOuterBevelPresetSnapshot() }
            func save(_ snapshot: BoardOuterBevelPresetSnapshot) throws { throw BoardOuterBevelPresetError.saveFailed }
            func clear() {}
        }

        let controller = BoardOuterBevelPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.deep))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardOuterBevelPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardOuterBevelPresetCardView(
            snapshot: BoardOuterBevelPresetSnapshot(style: .off, emphasizeInFocusMode: true, softenInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Focus Boost: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board outer bevel: Off")
        _ = offCard.body

        let lightCard = BoardOuterBevelPresetCardView(
            snapshot: BoardOuterBevelPresetSnapshot(style: .thin, emphasizeInFocusMode: true, softenInDarkMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Focus Boost: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Dark Soft: Off")
        _ = lightCard.body

        var selected: BoardOuterBevelStyle?
        let pronouncedCard = BoardOuterBevelPresetCardView(
            snapshot: BoardOuterBevelPresetSnapshot(style: .deep, emphasizeInFocusMode: false, softenInDarkMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.medium)
        XCTAssertEqual(selected, .medium)
        _ = pronouncedCard.body

        var didReset = false
        let banner = BoardOuterBevelPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
