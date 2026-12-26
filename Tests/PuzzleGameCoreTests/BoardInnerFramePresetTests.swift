import XCTest
@testable import PuzzleGameCore

final class BoardInnerFramePresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = BoardInnerFramePresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .hairline)
        XCTAssertEqual(defaultSnapshot.effectiveFrameWidth(), 1.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveFrameWidth(isNewHighScore: true), 1.15, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveFrameWidth(isPaused: true), 0.65, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Hairline (score-accent, pause-dim)")

        let offSnapshot = BoardInnerFramePresetSnapshot(style: .off, emphasizeOnHighScore: true, dimWhenPaused: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveFrameWidth(isNewHighScore: true, isPaused: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = BoardInnerFramePresetSnapshot(style: .bold, emphasizeOnHighScore: false, dimWhenPaused: false)
        XCTAssertEqual(maxPlain.effectiveFrameWidth(isNewHighScore: true, isPaused: true), 3.5, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Bold")

        let maxScaled = BoardInnerFramePresetSnapshot(style: .bold, emphasizeOnHighScore: true, dimWhenPaused: false)
        let scaledValue = maxScaled.effectiveFrameWidth(isNewHighScore: true)
        XCTAssertEqual(scaledValue, 4.025, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 6.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardInnerFramePresetController()
        XCTAssertFalse(controller.selectStyle(.hairline))
        XCTAssertFalse(controller.setEmphasizeOnHighScore(true))
        XCTAssertFalse(controller.setDimWhenPaused(true))

        XCTAssertTrue(controller.selectStyle(.crisp))
        XCTAssertTrue(controller.setDimWhenPaused(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Crisp (score-accent)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setEmphasizeOnHighScore(false))
        XCTAssertFalse(controller.setDimWhenPaused(true))
        XCTAssertTrue(controller.snapshot.emphasizeOnHighScore)
        XCTAssertFalse(controller.snapshot.dimWhenPaused)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardInnerFramePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_inner_frame_preset.v1"
        let store = UserDefaultsBoardInnerFramePresetStore(userDefaults: defaults, key: key)
        let controller = BoardInnerFramePresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.bold))
        XCTAssertTrue(controller.setEmphasizeOnHighScore(false))
        let reloaded = BoardInnerFramePresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.board_inner_frame_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardInnerFramePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setEmphasizeOnHighScore(true))
        XCTAssertFalse(corrupted.setDimWhenPaused(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardInnerFramePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardInnerFramePresetStore {
            func load() throws -> BoardInnerFramePresetSnapshot { BoardInnerFramePresetSnapshot() }
            func save(_ snapshot: BoardInnerFramePresetSnapshot) throws { throw BoardInnerFramePresetError.saveFailed }
            func clear() {}
        }

        let controller = BoardInnerFramePresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.bold))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardInnerFramePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardInnerFramePresetCardView(
            snapshot: BoardInnerFramePresetSnapshot(style: .off, emphasizeOnHighScore: true, dimWhenPaused: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Score Accent: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Pause Dim: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board inner frame: Off")
        _ = offCard.body

        let lightCard = BoardInnerFramePresetCardView(
            snapshot: BoardInnerFramePresetSnapshot(style: .hairline, emphasizeOnHighScore: true, dimWhenPaused: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Score Accent: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Pause Dim: Off")
        _ = lightCard.body

        var selected: BoardInnerFrameStyle?
        let pronouncedCard = BoardInnerFramePresetCardView(
            snapshot: BoardInnerFramePresetSnapshot(style: .bold, emphasizeOnHighScore: false, dimWhenPaused: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.crisp)
        XCTAssertEqual(selected, .crisp)
        _ = pronouncedCard.body

        var didReset = false
        let banner = BoardInnerFramePresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
