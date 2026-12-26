import XCTest
@testable import PuzzleGameCore

final class BoardSurfaceGrainPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = BoardSurfaceGrainPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .fine)
        XCTAssertEqual(defaultSnapshot.effectiveGrainOpacity(), 0.06, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveGrainOpacity(isExpanded: true), 0.069, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveGrainOpacity(isDarkMode: true), 0.039, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Fine (theme, dark-soft)")

        let offSnapshot = BoardSurfaceGrainPresetSnapshot(
            style: .off,
            matchBoardTheme: true,
            softenInDarkMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveGrainOpacity(isExpanded: true, isDarkMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = BoardSurfaceGrainPresetSnapshot(
            style: .stone,
            matchBoardTheme: false,
            softenInDarkMode: false
        )
        XCTAssertEqual(maxPlain.effectiveGrainOpacity(isExpanded: true, isDarkMode: true), 0.24, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Stone")

        let maxScaled = BoardSurfaceGrainPresetSnapshot(
            style: .stone,
            matchBoardTheme: true,
            softenInDarkMode: false
        )
        let scaledValue = maxScaled.effectiveGrainOpacity(isExpanded: true)
        XCTAssertEqual(scaledValue, 0.276, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardSurfaceGrainPresetController()
        XCTAssertFalse(controller.selectStyle(.fine))
        XCTAssertFalse(controller.setMatchBoardTheme(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.paper))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Paper (theme)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setMatchBoardTheme(false))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertTrue(controller.snapshot.matchBoardTheme)
        XCTAssertFalse(controller.snapshot.softenInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardSurfaceGrainPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_surface_grain_preset.v1"
        let store = UserDefaultsBoardSurfaceGrainPresetStore(userDefaults: defaults, key: key)
        let controller = BoardSurfaceGrainPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.stone))
        XCTAssertTrue(controller.setMatchBoardTheme(false))
        let reloaded = BoardSurfaceGrainPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.board_surface_grain_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardSurfaceGrainPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setMatchBoardTheme(true))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardSurfaceGrainPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardSurfaceGrainPresetStore {
            func load() throws -> BoardSurfaceGrainPresetSnapshot {
                BoardSurfaceGrainPresetSnapshot()
            }
            func save(_ snapshot: BoardSurfaceGrainPresetSnapshot) throws {
                throw BoardSurfaceGrainPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = BoardSurfaceGrainPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.stone))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardSurfaceGrainPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardSurfaceGrainPresetCardView(
            snapshot: BoardSurfaceGrainPresetSnapshot(style: .off, matchBoardTheme: true, softenInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Theme Match: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board surface grain: Off")
        _ = offCard.body

        let lightCard = BoardSurfaceGrainPresetCardView(
            snapshot: BoardSurfaceGrainPresetSnapshot(style: .fine, matchBoardTheme: true, softenInDarkMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Theme Match: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Dark Soft: Off")
        _ = lightCard.body

        var selected: BoardSurfaceGrainStyle?
        let pronouncedCard = BoardSurfaceGrainPresetCardView(
            snapshot: BoardSurfaceGrainPresetSnapshot(style: .stone, matchBoardTheme: false, softenInDarkMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.paper)
        XCTAssertEqual(selected, .paper)
        _ = pronouncedCard.body

        var didReset = false
        let banner = BoardSurfaceGrainPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
