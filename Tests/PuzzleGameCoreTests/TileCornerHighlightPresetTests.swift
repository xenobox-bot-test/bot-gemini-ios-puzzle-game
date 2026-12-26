import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileCornerHighlightPresetTests: XCTestCase {
    func testSnapshotOpacityGuardsAndStatusLabels() {
        let defaultSnapshot = TileCornerHighlightPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .delicate)
        XCTAssertTrue(defaultSnapshot.topLeadingOnly)
        XCTAssertTrue(defaultSnapshot.softenInDarkMode)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isDarkMode: false), 0.14, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isDarkMode: true), 0.084, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Delicate (top-leading, dark-soft)")

        let off = TileCornerHighlightPresetSnapshot(
            style: .off,
            topLeadingOnly: true,
            softenInDarkMode: true
        )
        XCTAssertFalse(off.isEnabled)
        XCTAssertEqual(off.effectiveOpacity(isDarkMode: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(off.statusLabel, "Off")

        let gleamingPlain = TileCornerHighlightPresetSnapshot(
            style: .gleaming,
            topLeadingOnly: false,
            softenInDarkMode: false
        )
        XCTAssertEqual(gleamingPlain.effectiveOpacity(isDarkMode: true), 0.42, accuracy: 0.0001)
        XCTAssertEqual(gleamingPlain.statusLabel, "Gleaming")
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = TileCornerHighlightPresetController()
        XCTAssertFalse(controller.selectStyle(.delicate))
        XCTAssertFalse(controller.setTopLeadingOnly(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.crisp))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Crisp (top-leading)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setTopLeadingOnly(false))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertTrue(controller.snapshot.topLeadingOnly)
        XCTAssertFalse(controller.snapshot.softenInDarkMode)

        XCTAssertTrue(controller.selectStyle(.gleaming))
        XCTAssertTrue(controller.setTopLeadingOnly(false))
        XCTAssertFalse(controller.snapshot.topLeadingOnly)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileCornerHighlightPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_corner_highlight_preset.v1"

        let store = UserDefaultsTileCornerHighlightPresetStore(userDefaults: defaults, key: key)
        let controller = TileCornerHighlightPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.gleaming))
        XCTAssertTrue(controller.setTopLeadingOnly(false))

        let reloaded = TileCornerHighlightPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .gleaming)
        XCTAssertFalse(reloaded.snapshot.topLeadingOnly)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = TileCornerHighlightPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setTopLeadingOnly(true))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileCornerHighlightPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTileCornerHighlightPresetStore: TileCornerHighlightPresetStore {
            private(set) var clearCount = 0
            private let snapshot = TileCornerHighlightPresetSnapshot()

            func load() throws -> TileCornerHighlightPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TileCornerHighlightPresetSnapshot) throws {
                throw TileCornerHighlightPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTileCornerHighlightPresetStore()
        let controller = TileCornerHighlightPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.crisp))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TileCornerHighlightPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = TileCornerHighlightPresetCardView(
            snapshot: TileCornerHighlightPresetSnapshot(style: .off, topLeadingOnly: true, softenInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.topLeadingButtonLabel, "Top Leading: Disabled")
        XCTAssertEqual(offCard.darkSoftButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile corner highlight: Off")
        _ = offCard.body

        let delicateCard = TileCornerHighlightPresetCardView(
            snapshot: TileCornerHighlightPresetSnapshot(style: .delicate, topLeadingOnly: true, softenInDarkMode: false)
        )
        XCTAssertEqual(delicateCard.visualState, .soft)
        XCTAssertEqual(delicateCard.topLeadingButtonLabel, "Top Leading: On")
        XCTAssertEqual(delicateCard.darkSoftButtonLabel, "Dark Soft: Off")
        _ = delicateCard.body

        var selectedStyle: TileCornerHighlightStyle?
        var toggledTopLeading = false
        var toggledDark = false
        let gleamingCard = TileCornerHighlightPresetCardView(
            snapshot: TileCornerHighlightPresetSnapshot(style: .gleaming, topLeadingOnly: true, softenInDarkMode: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleTopLeadingOnly: { toggledTopLeading = true },
            onToggleSoftenInDarkMode: { toggledDark = true }
        )
        XCTAssertEqual(gleamingCard.visualState, .bright)
        XCTAssertTrue(gleamingCard.accessibilitySummary.contains("Applied to top leading corner only"))
        XCTAssertTrue(gleamingCard.accessibilitySummary.contains("Softened in dark mode"))
        gleamingCard.onSelectStyle?(.crisp)
        gleamingCard.onToggleTopLeadingOnly?()
        gleamingCard.onToggleSoftenInDarkMode?()
        XCTAssertEqual(selectedStyle, .crisp)
        XCTAssertTrue(toggledTopLeading)
        XCTAssertTrue(toggledDark)
        _ = gleamingCard.body

        var didReset = false
        let errorBanner = TileCornerHighlightPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
