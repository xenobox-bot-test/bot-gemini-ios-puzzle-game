import XCTest
@testable import PuzzleGameCore

final class TileBevelEdgePresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = TileBevelEdgePresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .crisp)
        XCTAssertEqual(defaultSnapshot.effectiveBevelStrength(), 0.1, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveBevelStrength(isExpanded: true), 0.11, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveBevelStrength(isDarkMode: true), 0.06, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Crisp (top-lit, dark-soft)")

        let offSnapshot = TileBevelEdgePresetSnapshot(
            style: .off,
            highlightTopEdge: true,
            softenInDarkMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveBevelStrength(isExpanded: true, isDarkMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = TileBevelEdgePresetSnapshot(
            style: .sculpted,
            highlightTopEdge: false,
            softenInDarkMode: false
        )
        XCTAssertEqual(maxPlain.effectiveBevelStrength(isExpanded: true, isDarkMode: true), 0.3, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Sculpted")

        let maxScaled = TileBevelEdgePresetSnapshot(
            style: .sculpted,
            highlightTopEdge: true,
            softenInDarkMode: false
        )
        let scaledValue = maxScaled.effectiveBevelStrength(isExpanded: true)
        XCTAssertEqual(scaledValue, 0.33, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileBevelEdgePresetController()
        XCTAssertFalse(controller.selectStyle(.crisp))
        XCTAssertFalse(controller.setHighlightTopEdge(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.rounded))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Rounded (top-lit)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setHighlightTopEdge(false))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertTrue(controller.snapshot.highlightTopEdge)
        XCTAssertFalse(controller.snapshot.softenInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileBevelEdgePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.tile_bevel_edge_preset.v1"
        let store = UserDefaultsTileBevelEdgePresetStore(userDefaults: defaults, key: key)
        let controller = TileBevelEdgePresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.sculpted))
        XCTAssertTrue(controller.setHighlightTopEdge(false))
        let reloaded = TileBevelEdgePresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.tile_bevel_edge_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = TileBevelEdgePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setHighlightTopEdge(true))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileBevelEdgePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: TileBevelEdgePresetStore {
            func load() throws -> TileBevelEdgePresetSnapshot {
                TileBevelEdgePresetSnapshot()
            }
            func save(_ snapshot: TileBevelEdgePresetSnapshot) throws {
                throw TileBevelEdgePresetError.saveFailed
            }
            func clear() {}
        }

        let controller = TileBevelEdgePresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.sculpted))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, TileBevelEdgePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = TileBevelEdgePresetCardView(
            snapshot: TileBevelEdgePresetSnapshot(style: .off, highlightTopEdge: true, softenInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Top Highlight: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile bevel edge: Off")
        _ = offCard.body

        let lightCard = TileBevelEdgePresetCardView(
            snapshot: TileBevelEdgePresetSnapshot(style: .crisp, highlightTopEdge: true, softenInDarkMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Top Highlight: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Dark Soft: Off")
        _ = lightCard.body

        var selected: TileBevelEdgeStyle?
        let pronouncedCard = TileBevelEdgePresetCardView(
            snapshot: TileBevelEdgePresetSnapshot(style: .sculpted, highlightTopEdge: false, softenInDarkMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.rounded)
        XCTAssertEqual(selected, .rounded)
        _ = pronouncedCard.body

        var didReset = false
        let banner = TileBevelEdgePresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
