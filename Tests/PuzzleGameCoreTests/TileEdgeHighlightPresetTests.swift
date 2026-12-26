import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileEdgeHighlightPresetTests: XCTestCase {
    func testSnapshotOpacityGuardsAndStatusLabels() {
        let defaultSnapshot = TileEdgeHighlightPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .hairline)
        XCTAssertTrue(defaultSnapshot.dimInDarkMode)
        XCTAssertTrue(defaultSnapshot.topAndLeadingOnly)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isDarkMode: false), 0.2, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isDarkMode: true), 0.12, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Hairline (dark-dim, top-leading)")

        let off = TileEdgeHighlightPresetSnapshot(
            style: .off,
            dimInDarkMode: true,
            topAndLeadingOnly: true
        )
        XCTAssertFalse(off.isEnabled)
        XCTAssertEqual(off.effectiveOpacity(isDarkMode: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(off.statusLabel, "Off")

        let rimPlain = TileEdgeHighlightPresetSnapshot(
            style: .rimLit,
            dimInDarkMode: false,
            topAndLeadingOnly: false
        )
        XCTAssertEqual(rimPlain.effectiveOpacity(isDarkMode: true), 0.65, accuracy: 0.0001)
        XCTAssertEqual(rimPlain.statusLabel, "Rim Lit")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = TileEdgeHighlightPresetController()
        XCTAssertFalse(controller.selectStyle(.hairline))
        XCTAssertFalse(controller.setDimInDarkMode(true))
        XCTAssertFalse(controller.setTopAndLeadingOnly(true))

        XCTAssertTrue(controller.selectStyle(.crisp))
        XCTAssertTrue(controller.setTopAndLeadingOnly(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Crisp (dark-dim)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setDimInDarkMode(false))
        XCTAssertFalse(controller.setTopAndLeadingOnly(true))
        XCTAssertTrue(controller.snapshot.dimInDarkMode)
        XCTAssertFalse(controller.snapshot.topAndLeadingOnly)

        XCTAssertTrue(controller.selectStyle(.rimLit))
        XCTAssertTrue(controller.setDimInDarkMode(false))
        XCTAssertFalse(controller.snapshot.dimInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileEdgeHighlightPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_edge_highlight_preset.v1"

        let store = UserDefaultsTileEdgeHighlightPresetStore(userDefaults: defaults, key: key)
        let controller = TileEdgeHighlightPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.rimLit))
        XCTAssertTrue(controller.setDimInDarkMode(false))

        let reloaded = TileEdgeHighlightPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .rimLit)
        XCTAssertFalse(reloaded.snapshot.dimInDarkMode)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = TileEdgeHighlightPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setDimInDarkMode(true))
        XCTAssertFalse(corrupted.setTopAndLeadingOnly(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileEdgeHighlightPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTileEdgeHighlightPresetStore: TileEdgeHighlightPresetStore {
            private(set) var clearCount = 0
            private let snapshot = TileEdgeHighlightPresetSnapshot()

            func load() throws -> TileEdgeHighlightPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TileEdgeHighlightPresetSnapshot) throws {
                throw TileEdgeHighlightPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTileEdgeHighlightPresetStore()
        let controller = TileEdgeHighlightPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.crisp))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TileEdgeHighlightPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = TileEdgeHighlightPresetCardView(
            snapshot: TileEdgeHighlightPresetSnapshot(style: .off, dimInDarkMode: true, topAndLeadingOnly: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.darkDimButtonLabel, "Dark Dim: Disabled")
        XCTAssertEqual(offCard.topLeadingButtonLabel, "Top/Leading Only: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile edge highlight: Off")
        _ = offCard.body

        let softCard = TileEdgeHighlightPresetCardView(
            snapshot: TileEdgeHighlightPresetSnapshot(style: .hairline, dimInDarkMode: true, topAndLeadingOnly: false)
        )
        XCTAssertEqual(softCard.visualState, .soft)
        XCTAssertEqual(softCard.darkDimButtonLabel, "Dark Dim: On")
        XCTAssertEqual(softCard.topLeadingButtonLabel, "Top/Leading Only: Off")
        _ = softCard.body

        var selectedStyle: TileEdgeHighlightStyle?
        var toggledDark = false
        var toggledTop = false
        let sharpCard = TileEdgeHighlightPresetCardView(
            snapshot: TileEdgeHighlightPresetSnapshot(style: .rimLit, dimInDarkMode: true, topAndLeadingOnly: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleDimInDarkMode: { toggledDark = true },
            onToggleTopAndLeadingOnly: { toggledTop = true }
        )
        XCTAssertEqual(sharpCard.visualState, .sharp)
        XCTAssertEqual(sharpCard.darkDimButtonLabel, "Dark Dim: On")
        XCTAssertEqual(sharpCard.topLeadingButtonLabel, "Top/Leading Only: On")
        XCTAssertTrue(sharpCard.accessibilitySummary.contains("Dimmed in dark mode"))
        XCTAssertTrue(sharpCard.accessibilitySummary.contains("Applied to top and leading edges only"))
        sharpCard.onSelectStyle?(.crisp)
        sharpCard.onToggleDimInDarkMode?()
        sharpCard.onToggleTopAndLeadingOnly?()
        XCTAssertEqual(selectedStyle, .crisp)
        XCTAssertTrue(toggledDark)
        XCTAssertTrue(toggledTop)
        _ = sharpCard.body

        var didReset = false
        let errorBanner = TileEdgeHighlightPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
