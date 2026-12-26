import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileCornerGlossPresetTests: XCTestCase {
    func testSnapshotOpacityGuardsAndStatusLabels() {
        let defaultSnapshot = TileCornerGlossPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .satin)
        XCTAssertTrue(defaultSnapshot.reduceInDarkMode)
        XCTAssertTrue(defaultSnapshot.highlightTopCornerOnly)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.effectivePeakOpacity(isDarkMode: false), 0.14, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectivePeakOpacity(isDarkMode: true), 0.07, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Satin (dark-soft, top-corner)")

        let off = TileCornerGlossPresetSnapshot(
            style: .off,
            reduceInDarkMode: true,
            highlightTopCornerOnly: true
        )
        XCTAssertFalse(off.isEnabled)
        XCTAssertEqual(off.effectivePeakOpacity(isDarkMode: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(off.statusLabel, "Off")

        let crystalPlain = TileCornerGlossPresetSnapshot(
            style: .crystal,
            reduceInDarkMode: false,
            highlightTopCornerOnly: false
        )
        XCTAssertEqual(crystalPlain.effectivePeakOpacity(isDarkMode: true), 0.36, accuracy: 0.0001)
        XCTAssertEqual(crystalPlain.statusLabel, "Crystal")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = TileCornerGlossPresetController()
        XCTAssertFalse(controller.selectStyle(.satin))
        XCTAssertFalse(controller.setReduceInDarkMode(true))
        XCTAssertFalse(controller.setHighlightTopCornerOnly(true))

        XCTAssertTrue(controller.selectStyle(.sheen))
        XCTAssertTrue(controller.setHighlightTopCornerOnly(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Sheen (dark-soft)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setReduceInDarkMode(false))
        XCTAssertFalse(controller.setHighlightTopCornerOnly(true))
        XCTAssertTrue(controller.snapshot.reduceInDarkMode)
        XCTAssertFalse(controller.snapshot.highlightTopCornerOnly)

        XCTAssertTrue(controller.selectStyle(.crystal))
        XCTAssertTrue(controller.setReduceInDarkMode(false))
        XCTAssertFalse(controller.snapshot.reduceInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileCornerGlossPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_corner_gloss_preset.v1"

        let store = UserDefaultsTileCornerGlossPresetStore(userDefaults: defaults, key: key)
        let controller = TileCornerGlossPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.crystal))
        XCTAssertTrue(controller.setReduceInDarkMode(false))

        let reloaded = TileCornerGlossPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .crystal)
        XCTAssertFalse(reloaded.snapshot.reduceInDarkMode)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = TileCornerGlossPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setReduceInDarkMode(true))
        XCTAssertFalse(corrupted.setHighlightTopCornerOnly(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileCornerGlossPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTileCornerGlossPresetStore: TileCornerGlossPresetStore {
            private(set) var clearCount = 0
            private let snapshot = TileCornerGlossPresetSnapshot()

            func load() throws -> TileCornerGlossPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TileCornerGlossPresetSnapshot) throws {
                throw TileCornerGlossPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTileCornerGlossPresetStore()
        let controller = TileCornerGlossPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.sheen))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TileCornerGlossPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = TileCornerGlossPresetCardView(
            snapshot: TileCornerGlossPresetSnapshot(style: .off, reduceInDarkMode: true, highlightTopCornerOnly: true)
        )
        XCTAssertEqual(offCard.visualState, .matte)
        XCTAssertEqual(offCard.darkSoftButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.topCornerButtonLabel, "Top Corner Only: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Tile corner gloss: Off")
        _ = offCard.body

        let satinCard = TileCornerGlossPresetCardView(
            snapshot: TileCornerGlossPresetSnapshot(style: .satin, reduceInDarkMode: true, highlightTopCornerOnly: false)
        )
        XCTAssertEqual(satinCard.visualState, .subtle)
        XCTAssertEqual(satinCard.darkSoftButtonLabel, "Dark Soft: On")
        XCTAssertEqual(satinCard.topCornerButtonLabel, "Top Corner Only: Off")
        _ = satinCard.body

        var selectedStyle: TileCornerGlossStyle?
        var toggledDark = false
        var toggledTop = false
        let crystalCard = TileCornerGlossPresetCardView(
            snapshot: TileCornerGlossPresetSnapshot(style: .crystal, reduceInDarkMode: true, highlightTopCornerOnly: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleReduceInDarkMode: { toggledDark = true },
            onToggleHighlightTopCornerOnly: { toggledTop = true }
        )
        XCTAssertEqual(crystalCard.visualState, .glossy)
        XCTAssertEqual(crystalCard.darkSoftButtonLabel, "Dark Soft: On")
        XCTAssertEqual(crystalCard.topCornerButtonLabel, "Top Corner Only: On")
        XCTAssertTrue(crystalCard.accessibilitySummary.contains("Reduced in dark mode"))
        XCTAssertTrue(crystalCard.accessibilitySummary.contains("Applied to top corner only"))
        crystalCard.onSelectStyle?(.sheen)
        crystalCard.onToggleReduceInDarkMode?()
        crystalCard.onToggleHighlightTopCornerOnly?()
        XCTAssertEqual(selectedStyle, .sheen)
        XCTAssertTrue(toggledDark)
        XCTAssertTrue(toggledTop)
        _ = crystalCard.body

        var didReset = false
        let errorBanner = TileCornerGlossPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
