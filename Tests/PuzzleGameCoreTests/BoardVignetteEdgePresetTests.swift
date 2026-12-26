import XCTest
@testable import PuzzleGameCore

final class BoardVignetteEdgePresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = BoardVignetteEdgePresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .soft)
        XCTAssertEqual(defaultSnapshot.effectiveVignetteStrength(), 0.1, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveVignetteStrength(isExpanded: true), 0.115, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveVignetteStrength(isDarkMode: true), 0.065, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Soft (theme, dark-soft)")

        let offSnapshot = BoardVignetteEdgePresetSnapshot(
            style: .off,
            matchBoardTheme: true,
            softenInDarkMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveVignetteStrength(isExpanded: true, isDarkMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = BoardVignetteEdgePresetSnapshot(
            style: .dramatic,
            matchBoardTheme: false,
            softenInDarkMode: false
        )
        XCTAssertEqual(maxPlain.effectiveVignetteStrength(isExpanded: true, isDarkMode: true), 0.36, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Dramatic")

        let maxScaled = BoardVignetteEdgePresetSnapshot(
            style: .dramatic,
            matchBoardTheme: true,
            softenInDarkMode: false
        )
        let scaledValue = maxScaled.effectiveVignetteStrength(isExpanded: true)
        XCTAssertEqual(scaledValue, 0.414, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardVignetteEdgePresetController()
        XCTAssertFalse(controller.selectStyle(.soft))
        XCTAssertFalse(controller.setMatchBoardTheme(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.medium))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Medium (theme)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setMatchBoardTheme(false))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertTrue(controller.snapshot.matchBoardTheme)
        XCTAssertFalse(controller.snapshot.softenInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardVignetteEdgePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_vignette_edge_preset.v1"
        let store = UserDefaultsBoardVignetteEdgePresetStore(userDefaults: defaults, key: key)
        let controller = BoardVignetteEdgePresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.dramatic))
        XCTAssertTrue(controller.setMatchBoardTheme(false))
        let reloaded = BoardVignetteEdgePresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.board_vignette_edge_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardVignetteEdgePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setMatchBoardTheme(true))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardVignetteEdgePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardVignetteEdgePresetStore {
            func load() throws -> BoardVignetteEdgePresetSnapshot {
                BoardVignetteEdgePresetSnapshot()
            }
            func save(_ snapshot: BoardVignetteEdgePresetSnapshot) throws {
                throw BoardVignetteEdgePresetError.saveFailed
            }
            func clear() {}
        }

        let controller = BoardVignetteEdgePresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.dramatic))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardVignetteEdgePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardVignetteEdgePresetCardView(
            snapshot: BoardVignetteEdgePresetSnapshot(style: .off, matchBoardTheme: true, softenInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Theme Match: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board vignette edge: Off")
        _ = offCard.body

        let lightCard = BoardVignetteEdgePresetCardView(
            snapshot: BoardVignetteEdgePresetSnapshot(style: .soft, matchBoardTheme: true, softenInDarkMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Theme Match: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Dark Soft: Off")
        _ = lightCard.body

        var selected: BoardVignetteEdgeStyle?
        let pronouncedCard = BoardVignetteEdgePresetCardView(
            snapshot: BoardVignetteEdgePresetSnapshot(style: .dramatic, matchBoardTheme: false, softenInDarkMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.medium)
        XCTAssertEqual(selected, .medium)
        _ = pronouncedCard.body

        var didReset = false
        let banner = BoardVignetteEdgePresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
