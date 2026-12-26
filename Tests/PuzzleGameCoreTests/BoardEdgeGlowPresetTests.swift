import XCTest
@testable import PuzzleGameCore

final class BoardEdgeGlowPresetTests: XCTestCase {
    func testSnapshotRadiusGuardsAndStatusLabels() {
        let defaultSnapshot = BoardEdgeGlowPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.level, .gentle)
        XCTAssertEqual(defaultSnapshot.effectiveRadius(), 3.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveRadius(isLowPowerMode: true), 1.5, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Gentle (best-pulse, power-safe)")

        let offSnapshot = BoardEdgeGlowPresetSnapshot(
            level: .off,
            pulseOnBestScore: true,
            dimInLowPowerMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveRadius(), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let brightPlain = BoardEdgeGlowPresetSnapshot(
            level: .bright,
            pulseOnBestScore: false,
            dimInLowPowerMode: false
        )
        XCTAssertEqual(brightPlain.effectiveRadius(isLowPowerMode: true), 10.0, accuracy: 0.0001)
        XCTAssertEqual(brightPlain.statusLabel, "Bright")
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardEdgeGlowPresetController()
        XCTAssertFalse(controller.selectLevel(.gentle))
        XCTAssertFalse(controller.setPulseOnBestScore(true))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))

        XCTAssertTrue(controller.selectLevel(.vivid))
        XCTAssertTrue(controller.setDimInLowPowerMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Vivid (best-pulse)")

        XCTAssertTrue(controller.selectLevel(.off))
        XCTAssertFalse(controller.setPulseOnBestScore(false))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))
        XCTAssertTrue(controller.snapshot.pulseOnBestScore)
        XCTAssertFalse(controller.snapshot.dimInLowPowerMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardEdgeGlowPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_edge_glow_preset.v1"
        let store = UserDefaultsBoardEdgeGlowPresetStore(userDefaults: defaults, key: key)
        let controller = BoardEdgeGlowPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectLevel(.bright))
        XCTAssertTrue(controller.setPulseOnBestScore(false))
        let reloaded = BoardEdgeGlowPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-board-edge-glow".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardEdgeGlowPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectLevel(.off))
        XCTAssertFalse(corrupted.setPulseOnBestScore(true))
        XCTAssertFalse(corrupted.setDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardEdgeGlowPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardEdgeGlowPresetStore {
            func load() throws -> BoardEdgeGlowPresetSnapshot {
                BoardEdgeGlowPresetSnapshot()
            }
            func save(_ snapshot: BoardEdgeGlowPresetSnapshot) throws {
                throw BoardEdgeGlowPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = BoardEdgeGlowPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectLevel(.bright))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardEdgeGlowPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardEdgeGlowPresetCardView(
            snapshot: BoardEdgeGlowPresetSnapshot(level: .off, pulseOnBestScore: true, dimInLowPowerMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.bestPulseButtonLabel, "Best Pulse: Disabled")
        XCTAssertEqual(offCard.powerSafeButtonLabel, "Power Safe: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board edge glow: Off")
        _ = offCard.body

        let softCard = BoardEdgeGlowPresetCardView(
            snapshot: BoardEdgeGlowPresetSnapshot(level: .gentle, pulseOnBestScore: true, dimInLowPowerMode: false)
        )
        XCTAssertEqual(softCard.visualState, .soft)
        XCTAssertEqual(softCard.bestPulseButtonLabel, "Best Pulse: On")
        XCTAssertEqual(softCard.powerSafeButtonLabel, "Power Safe: Off")
        _ = softCard.body

        var selected: BoardEdgeGlowLevel?
        let vibrantCard = BoardEdgeGlowPresetCardView(
            snapshot: BoardEdgeGlowPresetSnapshot(level: .bright, pulseOnBestScore: false, dimInLowPowerMode: true),
            onSelectLevel: { selected = $0 }
        )
        XCTAssertEqual(vibrantCard.visualState, .vibrant)
        vibrantCard.onSelectLevel?(.vivid)
        XCTAssertEqual(selected, .vivid)
        _ = vibrantCard.body

        var didReset = false
        let banner = BoardEdgeGlowPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
