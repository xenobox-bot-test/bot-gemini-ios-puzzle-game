import XCTest
@testable import PuzzleGameCore

final class BoardInlayLinePresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = BoardInlayLinePresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .hairline)
        XCTAssertEqual(defaultSnapshot.effectiveInlayWeight(), 0.08, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveInlayWeight(isExpanded: true), 0.088, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveInlayWeight(isLowPowerMode: true), 0.04, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Hairline (tiered, eco)")

        let offSnapshot = BoardInlayLinePresetSnapshot(
            style: .off,
            followScoreTier: true,
            dimInLowPowerMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveInlayWeight(isExpanded: true, isLowPowerMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = BoardInlayLinePresetSnapshot(
            style: .framed,
            followScoreTier: false,
            dimInLowPowerMode: false
        )
        XCTAssertEqual(maxPlain.effectiveInlayWeight(isExpanded: true, isLowPowerMode: true), 0.3, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Framed")

        let maxScaled = BoardInlayLinePresetSnapshot(
            style: .framed,
            followScoreTier: true,
            dimInLowPowerMode: false
        )
        let scaledValue = maxScaled.effectiveInlayWeight(isExpanded: true)
        XCTAssertEqual(scaledValue, 0.33, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardInlayLinePresetController()
        XCTAssertFalse(controller.selectStyle(.hairline))
        XCTAssertFalse(controller.setFollowScoreTier(true))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))

        XCTAssertTrue(controller.selectStyle(.inset))
        XCTAssertTrue(controller.setDimInLowPowerMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Inset (tiered)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setFollowScoreTier(false))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))
        XCTAssertTrue(controller.snapshot.followScoreTier)
        XCTAssertFalse(controller.snapshot.dimInLowPowerMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardInlayLinePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_inlay_line_preset.v1"
        let store = UserDefaultsBoardInlayLinePresetStore(userDefaults: defaults, key: key)
        let controller = BoardInlayLinePresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.framed))
        XCTAssertTrue(controller.setFollowScoreTier(false))
        let reloaded = BoardInlayLinePresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.board_inlay_line_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardInlayLinePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setFollowScoreTier(true))
        XCTAssertFalse(corrupted.setDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardInlayLinePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardInlayLinePresetStore {
            func load() throws -> BoardInlayLinePresetSnapshot {
                BoardInlayLinePresetSnapshot()
            }
            func save(_ snapshot: BoardInlayLinePresetSnapshot) throws {
                throw BoardInlayLinePresetError.saveFailed
            }
            func clear() {}
        }

        let controller = BoardInlayLinePresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.framed))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardInlayLinePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardInlayLinePresetCardView(
            snapshot: BoardInlayLinePresetSnapshot(style: .off, followScoreTier: true, dimInLowPowerMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Score Tier: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Low Power Dim: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board inlay line: Off")
        _ = offCard.body

        let lightCard = BoardInlayLinePresetCardView(
            snapshot: BoardInlayLinePresetSnapshot(style: .hairline, followScoreTier: true, dimInLowPowerMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Score Tier: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Low Power Dim: Off")
        _ = lightCard.body

        var selected: BoardInlayLineStyle?
        let pronouncedCard = BoardInlayLinePresetCardView(
            snapshot: BoardInlayLinePresetSnapshot(style: .framed, followScoreTier: false, dimInLowPowerMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.inset)
        XCTAssertEqual(selected, .inset)
        _ = pronouncedCard.body

        var didReset = false
        let banner = BoardInlayLinePresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
