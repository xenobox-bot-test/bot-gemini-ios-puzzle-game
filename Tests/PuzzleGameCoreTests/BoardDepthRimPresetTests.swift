import XCTest
@testable import PuzzleGameCore

final class BoardDepthRimPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = BoardDepthRimPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .low)
        XCTAssertEqual(defaultSnapshot.effectiveRimDepth(), 0.1, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveRimDepth(isExpanded: true), 0.11, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveRimDepth(isLowPowerMode: true), 0.05, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Low (tiered, eco)")

        let offSnapshot = BoardDepthRimPresetSnapshot(
            style: .off,
            followScoreTier: true,
            dimInLowPowerMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveRimDepth(isExpanded: true, isLowPowerMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = BoardDepthRimPresetSnapshot(
            style: .deep,
            followScoreTier: false,
            dimInLowPowerMode: false
        )
        XCTAssertEqual(maxPlain.effectiveRimDepth(isExpanded: true, isLowPowerMode: true), 0.32, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Deep")

        let maxScaled = BoardDepthRimPresetSnapshot(
            style: .deep,
            followScoreTier: true,
            dimInLowPowerMode: false
        )
        let scaledValue = maxScaled.effectiveRimDepth(isExpanded: true)
        XCTAssertEqual(scaledValue, 0.352, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardDepthRimPresetController()
        XCTAssertFalse(controller.selectStyle(.low))
        XCTAssertFalse(controller.setFollowScoreTier(true))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))

        XCTAssertTrue(controller.selectStyle(.medium))
        XCTAssertTrue(controller.setDimInLowPowerMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Medium (tiered)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setFollowScoreTier(false))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))
        XCTAssertTrue(controller.snapshot.followScoreTier)
        XCTAssertFalse(controller.snapshot.dimInLowPowerMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardDepthRimPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_depth_rim_preset.v1"
        let store = UserDefaultsBoardDepthRimPresetStore(userDefaults: defaults, key: key)
        let controller = BoardDepthRimPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.deep))
        XCTAssertTrue(controller.setFollowScoreTier(false))
        let reloaded = BoardDepthRimPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.board_depth_rim_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardDepthRimPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setFollowScoreTier(true))
        XCTAssertFalse(corrupted.setDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardDepthRimPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardDepthRimPresetStore {
            func load() throws -> BoardDepthRimPresetSnapshot {
                BoardDepthRimPresetSnapshot()
            }
            func save(_ snapshot: BoardDepthRimPresetSnapshot) throws {
                throw BoardDepthRimPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = BoardDepthRimPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.deep))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardDepthRimPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardDepthRimPresetCardView(
            snapshot: BoardDepthRimPresetSnapshot(style: .off, followScoreTier: true, dimInLowPowerMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Score Tier: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Low Power Dim: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board depth rim: Off")
        _ = offCard.body

        let lightCard = BoardDepthRimPresetCardView(
            snapshot: BoardDepthRimPresetSnapshot(style: .low, followScoreTier: true, dimInLowPowerMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Score Tier: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Low Power Dim: Off")
        _ = lightCard.body

        var selected: BoardDepthRimStyle?
        let pronouncedCard = BoardDepthRimPresetCardView(
            snapshot: BoardDepthRimPresetSnapshot(style: .deep, followScoreTier: false, dimInLowPowerMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.medium)
        XCTAssertEqual(selected, .medium)
        _ = pronouncedCard.body

        var didReset = false
        let banner = BoardDepthRimPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
