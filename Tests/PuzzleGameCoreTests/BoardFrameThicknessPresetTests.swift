import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardFrameThicknessPresetTests: XCTestCase {
    func testSnapshotStrokeGuardsAndStatusLabels() {
        let defaultSnapshot = BoardFrameThicknessPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.thickness, .regular)
        XCTAssertTrue(defaultSnapshot.adaptForCompactWidth)
        XCTAssertFalse(defaultSnapshot.highContrastStroke)
        XCTAssertTrue(defaultSnapshot.isVisible)
        XCTAssertEqual(defaultSnapshot.effectiveStrokePoints(isCompactWidth: false), 2.5, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveStrokePoints(isCompactWidth: true), 1.5, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Regular (compact-fit)")

        let none = BoardFrameThicknessPresetSnapshot(
            thickness: .none,
            adaptForCompactWidth: true,
            highContrastStroke: true
        )
        XCTAssertFalse(none.isVisible)
        XCTAssertEqual(none.effectiveStrokePoints(isCompactWidth: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(none.statusLabel, "None")

        let chunkyPlain = BoardFrameThicknessPresetSnapshot(
            thickness: .chunky,
            adaptForCompactWidth: false,
            highContrastStroke: false
        )
        XCTAssertEqual(chunkyPlain.effectiveStrokePoints(isCompactWidth: true), 4.5, accuracy: 0.0001)
        XCTAssertEqual(chunkyPlain.statusLabel, "Chunky")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardFrameThicknessPresetController()
        XCTAssertFalse(controller.selectThickness(.regular))
        XCTAssertFalse(controller.setAdaptForCompactWidth(true))
        XCTAssertFalse(controller.setHighContrastStroke(false))

        XCTAssertTrue(controller.selectThickness(.hairline))
        XCTAssertTrue(controller.setHighContrastStroke(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Hairline (compact-fit, high-contrast)")

        XCTAssertTrue(controller.selectThickness(.none))
        XCTAssertFalse(controller.setAdaptForCompactWidth(false))
        XCTAssertFalse(controller.setHighContrastStroke(false))
        XCTAssertTrue(controller.snapshot.adaptForCompactWidth)
        XCTAssertTrue(controller.snapshot.highContrastStroke)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardFrameThicknessPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_frame_thickness_preset.v1"

        let store = UserDefaultsBoardFrameThicknessPresetStore(userDefaults: defaults, key: key)
        let controller = BoardFrameThicknessPresetController(store: store)
        XCTAssertTrue(controller.selectThickness(.chunky))
        XCTAssertTrue(controller.setAdaptForCompactWidth(false))

        let reloaded = BoardFrameThicknessPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.thickness, .chunky)
        XCTAssertFalse(reloaded.snapshot.adaptForCompactWidth)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardFrameThicknessPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectThickness(.none))
        XCTAssertFalse(corrupted.setAdaptForCompactWidth(true))
        XCTAssertFalse(corrupted.setHighContrastStroke(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardFrameThicknessPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardFrameThicknessPresetStore: BoardFrameThicknessPresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardFrameThicknessPresetSnapshot()

            func load() throws -> BoardFrameThicknessPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardFrameThicknessPresetSnapshot) throws {
                throw BoardFrameThicknessPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardFrameThicknessPresetStore()
        let controller = BoardFrameThicknessPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectThickness(.hairline))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardFrameThicknessPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let noneCard = BoardFrameThicknessPresetCardView(
            snapshot: BoardFrameThicknessPresetSnapshot(thickness: .none, adaptForCompactWidth: true, highContrastStroke: true)
        )
        XCTAssertEqual(noneCard.visualState, .borderless)
        XCTAssertEqual(noneCard.compactFitButtonLabel, "Compact Fit: Disabled")
        XCTAssertEqual(noneCard.highContrastButtonLabel, "High Contrast: Disabled")
        XCTAssertEqual(noneCard.accessibilitySummary, "Board frame thickness: None")
        _ = noneCard.body

        let hairlineCard = BoardFrameThicknessPresetCardView(
            snapshot: BoardFrameThicknessPresetSnapshot(thickness: .hairline, adaptForCompactWidth: true, highContrastStroke: false)
        )
        XCTAssertEqual(hairlineCard.visualState, .fine)
        XCTAssertEqual(hairlineCard.compactFitButtonLabel, "Compact Fit: On")
        XCTAssertEqual(hairlineCard.highContrastButtonLabel, "High Contrast: Off")
        _ = hairlineCard.body

        var selectedThickness: BoardFrameThicknessOption?
        var toggledCompact = false
        var toggledContrast = false
        let chunkyCard = BoardFrameThicknessPresetCardView(
            snapshot: BoardFrameThicknessPresetSnapshot(thickness: .chunky, adaptForCompactWidth: true, highContrastStroke: true),
            onSelectThickness: { selectedThickness = $0 },
            onToggleAdaptForCompactWidth: { toggledCompact = true },
            onToggleHighContrastStroke: { toggledContrast = true }
        )
        XCTAssertEqual(chunkyCard.visualState, .bold)
        XCTAssertEqual(chunkyCard.compactFitButtonLabel, "Compact Fit: On")
        XCTAssertEqual(chunkyCard.highContrastButtonLabel, "High Contrast: On")
        XCTAssertTrue(chunkyCard.accessibilitySummary.contains("Adapted for compact width"))
        XCTAssertTrue(chunkyCard.accessibilitySummary.contains("High contrast stroke enabled"))
        chunkyCard.onSelectThickness?(.regular)
        chunkyCard.onToggleAdaptForCompactWidth?()
        chunkyCard.onToggleHighContrastStroke?()
        XCTAssertEqual(selectedThickness, .regular)
        XCTAssertTrue(toggledCompact)
        XCTAssertTrue(toggledContrast)
        _ = chunkyCard.body

        var didReset = false
        let errorBanner = BoardFrameThicknessPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
