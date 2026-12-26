import XCTest
@testable import PuzzleGameCore

final class BoardRimGlowPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = BoardRimGlowPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .soft)
        XCTAssertEqual(defaultSnapshot.effectiveRimGlowOpacity(), 0.08, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveRimGlowOpacity(isNewHighScore: true), 0.096, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveRimGlowOpacity(isLowPowerMode: true), 0.044, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Soft (score-pulse, power-dim)")

        let offSnapshot = BoardRimGlowPresetSnapshot(style: .off, pulseOnHighScore: true, dimInLowPowerMode: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveRimGlowOpacity(isNewHighScore: true, isLowPowerMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = BoardRimGlowPresetSnapshot(style: .bright, pulseOnHighScore: false, dimInLowPowerMode: false)
        XCTAssertEqual(maxPlain.effectiveRimGlowOpacity(isNewHighScore: true, isLowPowerMode: true), 0.26, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Bright")

        let maxScaled = BoardRimGlowPresetSnapshot(style: .bright, pulseOnHighScore: true, dimInLowPowerMode: false)
        let scaledValue = maxScaled.effectiveRimGlowOpacity(isNewHighScore: true)
        XCTAssertEqual(scaledValue, 0.312, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardRimGlowPresetController()
        XCTAssertFalse(controller.selectStyle(.soft))
        XCTAssertFalse(controller.setPulseOnHighScore(true))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))

        XCTAssertTrue(controller.selectStyle(.halo))
        XCTAssertTrue(controller.setDimInLowPowerMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Halo (score-pulse)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setPulseOnHighScore(false))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))
        XCTAssertTrue(controller.snapshot.pulseOnHighScore)
        XCTAssertFalse(controller.snapshot.dimInLowPowerMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardRimGlowPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_rim_glow_preset.v1"
        let store = UserDefaultsBoardRimGlowPresetStore(userDefaults: defaults, key: key)
        let controller = BoardRimGlowPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.bright))
        XCTAssertTrue(controller.setPulseOnHighScore(false))
        let reloaded = BoardRimGlowPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.board_rim_glow_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardRimGlowPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setPulseOnHighScore(true))
        XCTAssertFalse(corrupted.setDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardRimGlowPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardRimGlowPresetStore {
            func load() throws -> BoardRimGlowPresetSnapshot { BoardRimGlowPresetSnapshot() }
            func save(_ snapshot: BoardRimGlowPresetSnapshot) throws { throw BoardRimGlowPresetError.saveFailed }
            func clear() {}
        }

        let controller = BoardRimGlowPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.bright))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardRimGlowPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardRimGlowPresetCardView(
            snapshot: BoardRimGlowPresetSnapshot(style: .off, pulseOnHighScore: true, dimInLowPowerMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Score Pulse: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Power Dim: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board rim glow: Off")
        _ = offCard.body

        let lightCard = BoardRimGlowPresetCardView(
            snapshot: BoardRimGlowPresetSnapshot(style: .soft, pulseOnHighScore: true, dimInLowPowerMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Score Pulse: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Power Dim: Off")
        _ = lightCard.body

        var selected: BoardRimGlowStyle?
        let pronouncedCard = BoardRimGlowPresetCardView(
            snapshot: BoardRimGlowPresetSnapshot(style: .bright, pulseOnHighScore: false, dimInLowPowerMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.halo)
        XCTAssertEqual(selected, .halo)
        _ = pronouncedCard.body

        var didReset = false
        let banner = BoardRimGlowPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
