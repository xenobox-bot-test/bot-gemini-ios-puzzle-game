import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardBorderStylePresetTests: XCTestCase {
    func testSnapshotStrokeWidthGuardsAndStatusLabels() {
        let defaultSnapshot = BoardBorderStylePresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .hairline)
        XCTAssertTrue(defaultSnapshot.adaptToHighContrast)
        XCTAssertTrue(defaultSnapshot.matchBoardThemeTint)
        XCTAssertEqual(defaultSnapshot.effectiveStrokeWidth(isHighContrast: false), 1.0)
        XCTAssertEqual(defaultSnapshot.effectiveStrokeWidth(isHighContrast: true), 2.0)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Hairline (high-contrast, theme-tint)")

        let hidden = BoardBorderStylePresetSnapshot(
            style: .none,
            adaptToHighContrast: true,
            matchBoardThemeTint: true
        )
        XCTAssertFalse(hidden.isVisible)
        XCTAssertEqual(hidden.effectiveStrokeWidth(isHighContrast: true), 0.0)
        XCTAssertEqual(hidden.statusLabel, "None")

        let plainBevel = BoardBorderStylePresetSnapshot(
            style: .bevel,
            adaptToHighContrast: false,
            matchBoardThemeTint: false
        )
        XCTAssertEqual(plainBevel.effectiveStrokeWidth(isHighContrast: true), 4.0)
        XCTAssertEqual(plainBevel.statusLabel, "Bevel")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardBorderStylePresetController()
        XCTAssertFalse(controller.selectStyle(.hairline))
        XCTAssertFalse(controller.setAdaptToHighContrast(true))
        XCTAssertFalse(controller.setMatchBoardThemeTint(true))

        XCTAssertTrue(controller.selectStyle(.doubleFrame))
        XCTAssertTrue(controller.setMatchBoardThemeTint(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Double Frame (high-contrast)")

        XCTAssertTrue(controller.selectStyle(.none))
        XCTAssertFalse(controller.setAdaptToHighContrast(false))
        XCTAssertFalse(controller.setMatchBoardThemeTint(true))
        XCTAssertTrue(controller.snapshot.adaptToHighContrast)
        XCTAssertFalse(controller.snapshot.matchBoardThemeTint)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardBorderStylePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_border_style_preset.v1"

        let store = UserDefaultsBoardBorderStylePresetStore(userDefaults: defaults, key: key)
        let controller = BoardBorderStylePresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.bevel))
        XCTAssertTrue(controller.setAdaptToHighContrast(false))

        let reloaded = BoardBorderStylePresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .bevel)
        XCTAssertFalse(reloaded.snapshot.adaptToHighContrast)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardBorderStylePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.none))
        XCTAssertFalse(corrupted.setAdaptToHighContrast(true))
        XCTAssertFalse(corrupted.setMatchBoardThemeTint(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardBorderStylePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardBorderStylePresetStore: BoardBorderStylePresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardBorderStylePresetSnapshot()

            func load() throws -> BoardBorderStylePresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardBorderStylePresetSnapshot) throws {
                throw BoardBorderStylePresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardBorderStylePresetStore()
        let controller = BoardBorderStylePresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.bevel))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardBorderStylePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let noneCard = BoardBorderStylePresetCardView(
            snapshot: BoardBorderStylePresetSnapshot(style: .none, adaptToHighContrast: true, matchBoardThemeTint: true)
        )
        XCTAssertEqual(noneCard.visualState, .hidden)
        XCTAssertEqual(noneCard.highContrastButtonLabel, "High Contrast: Disabled")
        XCTAssertEqual(noneCard.themeTintButtonLabel, "Theme Tint: Disabled")
        XCTAssertEqual(noneCard.accessibilitySummary, "Board border style: None")
        _ = noneCard.body

        let hairlineCard = BoardBorderStylePresetCardView(
            snapshot: BoardBorderStylePresetSnapshot(style: .hairline)
        )
        XCTAssertEqual(hairlineCard.visualState, .crisp)
        XCTAssertEqual(hairlineCard.highContrastButtonLabel, "High Contrast: On")
        XCTAssertEqual(hairlineCard.themeTintButtonLabel, "Theme Tint: On")
        _ = hairlineCard.body

        var selectedStyle: BoardBorderStyleOption?
        var toggledContrast = false
        var toggledTint = false
        let bevelCard = BoardBorderStylePresetCardView(
            snapshot: BoardBorderStylePresetSnapshot(style: .bevel, adaptToHighContrast: true, matchBoardThemeTint: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleAdaptToHighContrast: { toggledContrast = true },
            onToggleMatchBoardThemeTint: { toggledTint = true }
        )
        XCTAssertEqual(bevelCard.visualState, .bold)
        XCTAssertEqual(bevelCard.highContrastButtonLabel, "High Contrast: On")
        XCTAssertEqual(bevelCard.themeTintButtonLabel, "Theme Tint: On")
        XCTAssertTrue(bevelCard.accessibilitySummary.contains("High contrast stroke enabled"))
        XCTAssertTrue(bevelCard.accessibilitySummary.contains("Theme tint matched"))
        bevelCard.onSelectStyle?(.doubleFrame)
        bevelCard.onToggleAdaptToHighContrast?()
        bevelCard.onToggleMatchBoardThemeTint?()
        XCTAssertEqual(selectedStyle, .doubleFrame)
        XCTAssertTrue(toggledContrast)
        XCTAssertTrue(toggledTint)
        _ = bevelCard.body

        var didReset = false
        let errorBanner = BoardBorderStylePresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
