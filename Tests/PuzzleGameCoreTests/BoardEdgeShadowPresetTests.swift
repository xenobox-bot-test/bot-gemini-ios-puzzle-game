import XCTest
@testable import PuzzleGameCore

final class BoardEdgeShadowPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = BoardEdgeShadowPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .soft)
        XCTAssertEqual(defaultSnapshot.effectiveEdgeShadowRadius(), 6.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveEdgeShadowRadius(isMoving: true), 6.9, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveEdgeShadowRadius(isDarkMode: true), 3.6, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Soft (move-expand, dark-soft)")

        let offSnapshot = BoardEdgeShadowPresetSnapshot(style: .off, expandOnMove: true, softenInDarkMode: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveEdgeShadowRadius(isMoving: true, isDarkMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = BoardEdgeShadowPresetSnapshot(style: .deep, expandOnMove: false, softenInDarkMode: false)
        XCTAssertEqual(maxPlain.effectiveEdgeShadowRadius(isMoving: true, isDarkMode: true), 20.0, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Deep")

        let maxScaled = BoardEdgeShadowPresetSnapshot(style: .deep, expandOnMove: true, softenInDarkMode: false)
        let scaledValue = maxScaled.effectiveEdgeShadowRadius(isMoving: true)
        XCTAssertEqual(scaledValue, 23.0, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 28.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardEdgeShadowPresetController()
        XCTAssertFalse(controller.selectStyle(.soft))
        XCTAssertFalse(controller.setExpandOnMove(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.medium))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Medium (move-expand)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setExpandOnMove(false))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertTrue(controller.snapshot.expandOnMove)
        XCTAssertFalse(controller.snapshot.softenInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardEdgeShadowPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_edge_shadow_preset.v1"
        let store = UserDefaultsBoardEdgeShadowPresetStore(userDefaults: defaults, key: key)
        let controller = BoardEdgeShadowPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.deep))
        XCTAssertTrue(controller.setExpandOnMove(false))
        let reloaded = BoardEdgeShadowPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.board_edge_shadow_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardEdgeShadowPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setExpandOnMove(true))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardEdgeShadowPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardEdgeShadowPresetStore {
            func load() throws -> BoardEdgeShadowPresetSnapshot { BoardEdgeShadowPresetSnapshot() }
            func save(_ snapshot: BoardEdgeShadowPresetSnapshot) throws { throw BoardEdgeShadowPresetError.saveFailed }
            func clear() {}
        }

        let controller = BoardEdgeShadowPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.deep))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardEdgeShadowPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardEdgeShadowPresetCardView(
            snapshot: BoardEdgeShadowPresetSnapshot(style: .off, expandOnMove: true, softenInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Move Expand: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board edge shadow: Off")
        _ = offCard.body

        let lightCard = BoardEdgeShadowPresetCardView(
            snapshot: BoardEdgeShadowPresetSnapshot(style: .soft, expandOnMove: true, softenInDarkMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Move Expand: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Dark Soft: Off")
        _ = lightCard.body

        var selected: BoardEdgeShadowStyle?
        let pronouncedCard = BoardEdgeShadowPresetCardView(
            snapshot: BoardEdgeShadowPresetSnapshot(style: .deep, expandOnMove: false, softenInDarkMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.medium)
        XCTAssertEqual(selected, .medium)
        _ = pronouncedCard.body

        var didReset = false
        let banner = BoardEdgeShadowPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
