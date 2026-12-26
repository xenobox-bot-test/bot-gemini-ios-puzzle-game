import XCTest
@testable import PuzzleGameCore

final class BoardMatBorderPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = BoardMatBorderPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .slim)
        XCTAssertEqual(defaultSnapshot.effectiveMatWidth(), 4.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveMatWidth(boardSize: 5), 4.6, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveMatWidth(isDarkMode: true), 2.8, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Slim (large-expand, dark-mute)")

        let offSnapshot = BoardMatBorderPresetSnapshot(style: .off, expandOnLargeBoard: true, muteInDarkMode: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveMatWidth(boardSize: 6, isDarkMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = BoardMatBorderPresetSnapshot(style: .framed, expandOnLargeBoard: false, muteInDarkMode: false)
        XCTAssertEqual(maxPlain.effectiveMatWidth(boardSize: 6, isDarkMode: true), 12.0, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Framed")

        let maxScaled = BoardMatBorderPresetSnapshot(style: .framed, expandOnLargeBoard: true, muteInDarkMode: false)
        let scaledValue = maxScaled.effectiveMatWidth(boardSize: 5)
        XCTAssertEqual(scaledValue, 13.8, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 16.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardMatBorderPresetController()
        XCTAssertFalse(controller.selectStyle(.slim))
        XCTAssertFalse(controller.setExpandOnLargeBoard(true))
        XCTAssertFalse(controller.setMuteInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.classic))
        XCTAssertTrue(controller.setMuteInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Classic (large-expand)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setExpandOnLargeBoard(false))
        XCTAssertFalse(controller.setMuteInDarkMode(true))
        XCTAssertTrue(controller.snapshot.expandOnLargeBoard)
        XCTAssertFalse(controller.snapshot.muteInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardMatBorderPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_mat_border_preset.v1"
        let store = UserDefaultsBoardMatBorderPresetStore(userDefaults: defaults, key: key)
        let controller = BoardMatBorderPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.framed))
        XCTAssertTrue(controller.setExpandOnLargeBoard(false))
        let reloaded = BoardMatBorderPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.board_mat_border_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardMatBorderPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setExpandOnLargeBoard(true))
        XCTAssertFalse(corrupted.setMuteInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardMatBorderPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardMatBorderPresetStore {
            func load() throws -> BoardMatBorderPresetSnapshot { BoardMatBorderPresetSnapshot() }
            func save(_ snapshot: BoardMatBorderPresetSnapshot) throws { throw BoardMatBorderPresetError.saveFailed }
            func clear() {}
        }

        let controller = BoardMatBorderPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.framed))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardMatBorderPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardMatBorderPresetCardView(
            snapshot: BoardMatBorderPresetSnapshot(style: .off, expandOnLargeBoard: true, muteInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Large Board Expand: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Dark Mute: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board mat border: Off")
        _ = offCard.body

        let lightCard = BoardMatBorderPresetCardView(
            snapshot: BoardMatBorderPresetSnapshot(style: .slim, expandOnLargeBoard: true, muteInDarkMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Large Board Expand: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Dark Mute: Off")
        _ = lightCard.body

        var selected: BoardMatBorderStyle?
        let pronouncedCard = BoardMatBorderPresetCardView(
            snapshot: BoardMatBorderPresetSnapshot(style: .framed, expandOnLargeBoard: false, muteInDarkMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.classic)
        XCTAssertEqual(selected, .classic)
        _ = pronouncedCard.body

        var didReset = false
        let banner = BoardMatBorderPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
