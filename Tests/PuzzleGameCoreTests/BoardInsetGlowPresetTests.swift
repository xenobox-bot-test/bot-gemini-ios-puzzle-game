import XCTest
@testable import PuzzleGameCore

final class BoardInsetGlowPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = BoardInsetGlowPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .gentle)
        XCTAssertEqual(defaultSnapshot.effectiveInsetGlowOpacity(), 0.08, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveInsetGlowOpacity(streakCount: 3), 0.096, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveInsetGlowOpacity(isLowPowerMode: true), 0.044, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Gentle (streak-boost, power-dim)")

        let offSnapshot = BoardInsetGlowPresetSnapshot(style: .off, boostOnStreak: true, dimInLowPowerMode: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveInsetGlowOpacity(streakCount: 5, isLowPowerMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = BoardInsetGlowPresetSnapshot(style: .vivid, boostOnStreak: false, dimInLowPowerMode: false)
        XCTAssertEqual(maxPlain.effectiveInsetGlowOpacity(streakCount: 5, isLowPowerMode: true), 0.28, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Vivid")

        let maxScaled = BoardInsetGlowPresetSnapshot(style: .vivid, boostOnStreak: true, dimInLowPowerMode: false)
        let scaledValue = maxScaled.effectiveInsetGlowOpacity(streakCount: 4)
        XCTAssertEqual(scaledValue, 0.336, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardInsetGlowPresetController()
        XCTAssertFalse(controller.selectStyle(.gentle))
        XCTAssertFalse(controller.setBoostOnStreak(true))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))

        XCTAssertTrue(controller.selectStyle(.luminous))
        XCTAssertTrue(controller.setDimInLowPowerMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Luminous (streak-boost)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setBoostOnStreak(false))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))
        XCTAssertTrue(controller.snapshot.boostOnStreak)
        XCTAssertFalse(controller.snapshot.dimInLowPowerMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardInsetGlowPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_inset_glow_preset.v1"
        let store = UserDefaultsBoardInsetGlowPresetStore(userDefaults: defaults, key: key)
        let controller = BoardInsetGlowPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.vivid))
        XCTAssertTrue(controller.setBoostOnStreak(false))
        let reloaded = BoardInsetGlowPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.board_inset_glow_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardInsetGlowPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setBoostOnStreak(true))
        XCTAssertFalse(corrupted.setDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardInsetGlowPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardInsetGlowPresetStore {
            func load() throws -> BoardInsetGlowPresetSnapshot { BoardInsetGlowPresetSnapshot() }
            func save(_ snapshot: BoardInsetGlowPresetSnapshot) throws { throw BoardInsetGlowPresetError.saveFailed }
            func clear() {}
        }

        let controller = BoardInsetGlowPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.vivid))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardInsetGlowPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardInsetGlowPresetCardView(
            snapshot: BoardInsetGlowPresetSnapshot(style: .off, boostOnStreak: true, dimInLowPowerMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Streak Boost: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Power Dim: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board inset glow: Off")
        _ = offCard.body

        let lightCard = BoardInsetGlowPresetCardView(
            snapshot: BoardInsetGlowPresetSnapshot(style: .gentle, boostOnStreak: true, dimInLowPowerMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Streak Boost: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Power Dim: Off")
        _ = lightCard.body

        var selected: BoardInsetGlowStyle?
        let pronouncedCard = BoardInsetGlowPresetCardView(
            snapshot: BoardInsetGlowPresetSnapshot(style: .vivid, boostOnStreak: false, dimInLowPowerMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.luminous)
        XCTAssertEqual(selected, .luminous)
        _ = pronouncedCard.body

        var didReset = false
        let banner = BoardInsetGlowPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
