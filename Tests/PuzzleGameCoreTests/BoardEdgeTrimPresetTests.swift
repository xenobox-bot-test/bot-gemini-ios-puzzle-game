import XCTest
@testable import PuzzleGameCore

final class BoardEdgeTrimPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = BoardEdgeTrimPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .hairline)
        XCTAssertEqual(defaultSnapshot.effectiveTrimWeight(), 0.1, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveTrimWeight(isExpanded: true), 0.11, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveTrimWeight(isLowPowerMode: true), 0.05, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Hairline (theme, eco)")

        let offSnapshot = BoardEdgeTrimPresetSnapshot(
            style: .off,
            matchBoardTheme: true,
            dimInLowPowerMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveTrimWeight(isExpanded: true, isLowPowerMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = BoardEdgeTrimPresetSnapshot(
            style: .accented,
            matchBoardTheme: false,
            dimInLowPowerMode: false
        )
        XCTAssertEqual(maxPlain.effectiveTrimWeight(isExpanded: true, isLowPowerMode: true), 0.32, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Accented")

        let maxScaled = BoardEdgeTrimPresetSnapshot(
            style: .accented,
            matchBoardTheme: true,
            dimInLowPowerMode: false
        )
        let scaledValue = maxScaled.effectiveTrimWeight(isExpanded: true)
        XCTAssertEqual(scaledValue, 0.352, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardEdgeTrimPresetController()
        XCTAssertFalse(controller.selectStyle(.hairline))
        XCTAssertFalse(controller.setMatchBoardTheme(true))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))

        XCTAssertTrue(controller.selectStyle(.framed))
        XCTAssertTrue(controller.setDimInLowPowerMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Framed (theme)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setMatchBoardTheme(false))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))
        XCTAssertTrue(controller.snapshot.matchBoardTheme)
        XCTAssertFalse(controller.snapshot.dimInLowPowerMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardEdgeTrimPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_edge_trim_preset.v1"
        let store = UserDefaultsBoardEdgeTrimPresetStore(userDefaults: defaults, key: key)
        let controller = BoardEdgeTrimPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.accented))
        XCTAssertTrue(controller.setMatchBoardTheme(false))
        let reloaded = BoardEdgeTrimPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.board_edge_trim_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardEdgeTrimPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setMatchBoardTheme(true))
        XCTAssertFalse(corrupted.setDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardEdgeTrimPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardEdgeTrimPresetStore {
            func load() throws -> BoardEdgeTrimPresetSnapshot {
                BoardEdgeTrimPresetSnapshot()
            }
            func save(_ snapshot: BoardEdgeTrimPresetSnapshot) throws {
                throw BoardEdgeTrimPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = BoardEdgeTrimPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.accented))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardEdgeTrimPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardEdgeTrimPresetCardView(
            snapshot: BoardEdgeTrimPresetSnapshot(style: .off, matchBoardTheme: true, dimInLowPowerMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Theme Match: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Low Power Dim: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board edge trim: Off")
        _ = offCard.body

        let lightCard = BoardEdgeTrimPresetCardView(
            snapshot: BoardEdgeTrimPresetSnapshot(style: .hairline, matchBoardTheme: true, dimInLowPowerMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Theme Match: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Low Power Dim: Off")
        _ = lightCard.body

        var selected: BoardEdgeTrimStyle?
        let pronouncedCard = BoardEdgeTrimPresetCardView(
            snapshot: BoardEdgeTrimPresetSnapshot(style: .accented, matchBoardTheme: false, dimInLowPowerMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.framed)
        XCTAssertEqual(selected, .framed)
        _ = pronouncedCard.body

        var didReset = false
        let banner = BoardEdgeTrimPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
