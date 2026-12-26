import XCTest
@testable import PuzzleGameCore

final class BoardAccentGlowPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = BoardAccentGlowPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .calm)
        XCTAssertEqual(defaultSnapshot.effectiveAccentGlowOpacity(), 0.08, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveAccentGlowOpacity(isNewBest: true), 0.096, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveAccentGlowOpacity(isLowPowerMode: true), 0.04, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Calm (best-react, power-dim)")

        let offSnapshot = BoardAccentGlowPresetSnapshot(style: .off, reactToNewBest: true, dimInLowPowerMode: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveAccentGlowOpacity(isNewBest: true, isLowPowerMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = BoardAccentGlowPresetSnapshot(style: .radiant, reactToNewBest: false, dimInLowPowerMode: false)
        XCTAssertEqual(maxPlain.effectiveAccentGlowOpacity(isNewBest: true, isLowPowerMode: true), 0.3, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Radiant")

        let maxScaled = BoardAccentGlowPresetSnapshot(style: .radiant, reactToNewBest: true, dimInLowPowerMode: false)
        let scaledValue = maxScaled.effectiveAccentGlowOpacity(isNewBest: true)
        XCTAssertEqual(scaledValue, 0.36, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardAccentGlowPresetController()
        XCTAssertFalse(controller.selectStyle(.calm))
        XCTAssertFalse(controller.setReactToNewBest(true))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))

        XCTAssertTrue(controller.selectStyle(.vivid))
        XCTAssertTrue(controller.setDimInLowPowerMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Vivid (best-react)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setReactToNewBest(false))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))
        XCTAssertTrue(controller.snapshot.reactToNewBest)
        XCTAssertFalse(controller.snapshot.dimInLowPowerMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardAccentGlowPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_accent_glow_preset.v1"
        let store = UserDefaultsBoardAccentGlowPresetStore(userDefaults: defaults, key: key)
        let controller = BoardAccentGlowPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.radiant))
        XCTAssertTrue(controller.setReactToNewBest(false))
        let reloaded = BoardAccentGlowPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.board_accent_glow_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardAccentGlowPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setReactToNewBest(true))
        XCTAssertFalse(corrupted.setDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardAccentGlowPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardAccentGlowPresetStore {
            func load() throws -> BoardAccentGlowPresetSnapshot { BoardAccentGlowPresetSnapshot() }
            func save(_ snapshot: BoardAccentGlowPresetSnapshot) throws { throw BoardAccentGlowPresetError.saveFailed }
            func clear() {}
        }

        let controller = BoardAccentGlowPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.radiant))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardAccentGlowPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardAccentGlowPresetCardView(
            snapshot: BoardAccentGlowPresetSnapshot(style: .off, reactToNewBest: true, dimInLowPowerMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Best React: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Power Dim: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board accent glow: Off")
        _ = offCard.body

        let lightCard = BoardAccentGlowPresetCardView(
            snapshot: BoardAccentGlowPresetSnapshot(style: .calm, reactToNewBest: true, dimInLowPowerMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Best React: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Power Dim: Off")
        _ = lightCard.body

        var selected: BoardAccentGlowStyle?
        let pronouncedCard = BoardAccentGlowPresetCardView(
            snapshot: BoardAccentGlowPresetSnapshot(style: .radiant, reactToNewBest: false, dimInLowPowerMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.vivid)
        XCTAssertEqual(selected, .vivid)
        _ = pronouncedCard.body

        var didReset = false
        let banner = BoardAccentGlowPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
