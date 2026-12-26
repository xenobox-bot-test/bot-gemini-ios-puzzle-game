import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardInnerHighlightPresetTests: XCTestCase {
    func testSnapshotOpacityGuardsAndStatusLabels() {
        let defaultSnapshot = BoardInnerHighlightPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .hairline)
        XCTAssertTrue(defaultSnapshot.softenInDarkMode)
        XCTAssertTrue(defaultSnapshot.topEdgeOnly)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isDarkMode: false), 0.14, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isDarkMode: true), 0.07, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Hairline (dark-soft, top-edge)")

        let none = BoardInnerHighlightPresetSnapshot(
            style: .none,
            softenInDarkMode: true,
            topEdgeOnly: true
        )
        XCTAssertFalse(none.isEnabled)
        XCTAssertEqual(none.effectiveOpacity(isDarkMode: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(none.statusLabel, "None")

        let sheenPlain = BoardInnerHighlightPresetSnapshot(
            style: .sheen,
            softenInDarkMode: false,
            topEdgeOnly: false
        )
        XCTAssertEqual(sheenPlain.effectiveOpacity(isDarkMode: true), 0.34, accuracy: 0.0001)
        XCTAssertEqual(sheenPlain.statusLabel, "Sheen")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardInnerHighlightPresetController()
        XCTAssertFalse(controller.selectStyle(.hairline))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertFalse(controller.setTopEdgeOnly(true))

        XCTAssertTrue(controller.selectStyle(.bevel))
        XCTAssertTrue(controller.setTopEdgeOnly(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Bevel (dark-soft)")

        XCTAssertTrue(controller.selectStyle(.none))
        XCTAssertFalse(controller.setSoftenInDarkMode(false))
        XCTAssertFalse(controller.setTopEdgeOnly(true))
        XCTAssertTrue(controller.snapshot.softenInDarkMode)
        XCTAssertFalse(controller.snapshot.topEdgeOnly)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardInnerHighlightPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_inner_highlight_preset.v1"

        let store = UserDefaultsBoardInnerHighlightPresetStore(userDefaults: defaults, key: key)
        let controller = BoardInnerHighlightPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.sheen))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))

        let reloaded = BoardInnerHighlightPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .sheen)
        XCTAssertFalse(reloaded.snapshot.softenInDarkMode)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardInnerHighlightPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.none))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(true))
        XCTAssertFalse(corrupted.setTopEdgeOnly(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardInnerHighlightPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardInnerHighlightPresetStore: BoardInnerHighlightPresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardInnerHighlightPresetSnapshot()

            func load() throws -> BoardInnerHighlightPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardInnerHighlightPresetSnapshot) throws {
                throw BoardInnerHighlightPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardInnerHighlightPresetStore()
        let controller = BoardInnerHighlightPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.bevel))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardInnerHighlightPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let noneCard = BoardInnerHighlightPresetCardView(
            snapshot: BoardInnerHighlightPresetSnapshot(style: .none, softenInDarkMode: true, topEdgeOnly: true)
        )
        XCTAssertEqual(noneCard.visualState, .off)
        XCTAssertEqual(noneCard.darkSoftButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(noneCard.topEdgeButtonLabel, "Top Edge Only: Disabled")
        XCTAssertEqual(noneCard.accessibilitySummary, "Board inner highlight: None")
        _ = noneCard.body

        let hairlineCard = BoardInnerHighlightPresetCardView(
            snapshot: BoardInnerHighlightPresetSnapshot(style: .hairline, softenInDarkMode: true, topEdgeOnly: false)
        )
        XCTAssertEqual(hairlineCard.visualState, .crisp)
        XCTAssertEqual(hairlineCard.darkSoftButtonLabel, "Dark Soft: On")
        XCTAssertEqual(hairlineCard.topEdgeButtonLabel, "Top Edge Only: Off")
        _ = hairlineCard.body

        var selectedStyle: BoardInnerHighlightOption?
        var toggledDark = false
        var toggledTop = false
        let sheenCard = BoardInnerHighlightPresetCardView(
            snapshot: BoardInnerHighlightPresetSnapshot(style: .sheen, softenInDarkMode: true, topEdgeOnly: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleSoftenInDarkMode: { toggledDark = true },
            onToggleTopEdgeOnly: { toggledTop = true }
        )
        XCTAssertEqual(sheenCard.visualState, .glossy)
        XCTAssertEqual(sheenCard.darkSoftButtonLabel, "Dark Soft: On")
        XCTAssertEqual(sheenCard.topEdgeButtonLabel, "Top Edge Only: On")
        XCTAssertTrue(sheenCard.accessibilitySummary.contains("Softened in dark mode"))
        XCTAssertTrue(sheenCard.accessibilitySummary.contains("Top edge only"))
        sheenCard.onSelectStyle?(.bevel)
        sheenCard.onToggleSoftenInDarkMode?()
        sheenCard.onToggleTopEdgeOnly?()
        XCTAssertEqual(selectedStyle, .bevel)
        XCTAssertTrue(toggledDark)
        XCTAssertTrue(toggledTop)
        _ = sheenCard.body

        var didReset = false
        let errorBanner = BoardInnerHighlightPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
