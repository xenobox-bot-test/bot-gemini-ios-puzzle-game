import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardOuterRimPresetTests: XCTestCase {
    func testSnapshotWidthGuardsAndStatusLabels() {
        let defaultSnapshot = BoardOuterRimPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .slim)
        XCTAssertTrue(defaultSnapshot.scaleForCompactWidth)
        XCTAssertFalse(defaultSnapshot.accentuateInFocusMode)
        XCTAssertTrue(defaultSnapshot.isVisible)
        XCTAssertEqual(defaultSnapshot.effectiveWidthPoints(isCompactWidth: false, isFocusMode: false), 2.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveWidthPoints(isCompactWidth: true, isFocusMode: false), 1.5, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Slim (compact-scale)")

        let none = BoardOuterRimPresetSnapshot(
            style: .none,
            scaleForCompactWidth: true,
            accentuateInFocusMode: true
        )
        XCTAssertFalse(none.isVisible)
        XCTAssertEqual(none.effectiveWidthPoints(isCompactWidth: false, isFocusMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(none.statusLabel, "None")

        let framedFocus = BoardOuterRimPresetSnapshot(
            style: .framed,
            scaleForCompactWidth: false,
            accentuateInFocusMode: true
        )
        XCTAssertEqual(framedFocus.effectiveWidthPoints(isCompactWidth: true, isFocusMode: false), 6.5, accuracy: 0.0001)
        XCTAssertEqual(framedFocus.effectiveWidthPoints(isCompactWidth: true, isFocusMode: true), 7.5, accuracy: 0.0001)
        XCTAssertEqual(framedFocus.statusLabel, "Framed (focus-accent)")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardOuterRimPresetController()
        XCTAssertFalse(controller.selectStyle(.slim))
        XCTAssertFalse(controller.setScaleForCompactWidth(true))
        XCTAssertFalse(controller.setAccentuateInFocusMode(false))

        XCTAssertTrue(controller.selectStyle(.beveled))
        XCTAssertTrue(controller.setAccentuateInFocusMode(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Beveled (compact-scale, focus-accent)")

        XCTAssertTrue(controller.selectStyle(.none))
        XCTAssertFalse(controller.setScaleForCompactWidth(false))
        XCTAssertFalse(controller.setAccentuateInFocusMode(false))
        XCTAssertTrue(controller.snapshot.scaleForCompactWidth)
        XCTAssertTrue(controller.snapshot.accentuateInFocusMode)

        XCTAssertTrue(controller.selectStyle(.framed))
        XCTAssertTrue(controller.setScaleForCompactWidth(false))
        XCTAssertFalse(controller.snapshot.scaleForCompactWidth)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardOuterRimPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_outer_rim_preset.v1"

        let store = UserDefaultsBoardOuterRimPresetStore(userDefaults: defaults, key: key)
        let controller = BoardOuterRimPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.framed))
        XCTAssertTrue(controller.setScaleForCompactWidth(false))

        let reloaded = BoardOuterRimPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .framed)
        XCTAssertFalse(reloaded.snapshot.scaleForCompactWidth)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardOuterRimPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.none))
        XCTAssertFalse(corrupted.setScaleForCompactWidth(true))
        XCTAssertFalse(corrupted.setAccentuateInFocusMode(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardOuterRimPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardOuterRimPresetStore: BoardOuterRimPresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardOuterRimPresetSnapshot()

            func load() throws -> BoardOuterRimPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardOuterRimPresetSnapshot) throws {
                throw BoardOuterRimPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardOuterRimPresetStore()
        let controller = BoardOuterRimPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.beveled))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardOuterRimPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let noneCard = BoardOuterRimPresetCardView(
            snapshot: BoardOuterRimPresetSnapshot(style: .none, scaleForCompactWidth: true, accentuateInFocusMode: true)
        )
        XCTAssertEqual(noneCard.visualState, .rimless)
        XCTAssertEqual(noneCard.compactScaleButtonLabel, "Compact Scale: Disabled")
        XCTAssertEqual(noneCard.focusAccentButtonLabel, "Focus Accent: Disabled")
        XCTAssertEqual(noneCard.accessibilitySummary, "Board outer rim: None")
        _ = noneCard.body

        let slimCard = BoardOuterRimPresetCardView(
            snapshot: BoardOuterRimPresetSnapshot(style: .slim, scaleForCompactWidth: true, accentuateInFocusMode: false)
        )
        XCTAssertEqual(slimCard.visualState, .light)
        XCTAssertEqual(slimCard.compactScaleButtonLabel, "Compact Scale: On")
        XCTAssertEqual(slimCard.focusAccentButtonLabel, "Focus Accent: Off")
        _ = slimCard.body

        var selectedStyle: BoardOuterRimStyle?
        var toggledCompact = false
        var toggledFocus = false
        let framedCard = BoardOuterRimPresetCardView(
            snapshot: BoardOuterRimPresetSnapshot(style: .framed, scaleForCompactWidth: true, accentuateInFocusMode: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleScaleForCompactWidth: { toggledCompact = true },
            onToggleAccentuateInFocusMode: { toggledFocus = true }
        )
        XCTAssertEqual(framedCard.visualState, .pronounced)
        XCTAssertEqual(framedCard.compactScaleButtonLabel, "Compact Scale: On")
        XCTAssertEqual(framedCard.focusAccentButtonLabel, "Focus Accent: On")
        XCTAssertTrue(framedCard.accessibilitySummary.contains("Scaled for compact width"))
        XCTAssertTrue(framedCard.accessibilitySummary.contains("Accentuated in focus mode"))
        framedCard.onSelectStyle?(.beveled)
        framedCard.onToggleScaleForCompactWidth?()
        framedCard.onToggleAccentuateInFocusMode?()
        XCTAssertEqual(selectedStyle, .beveled)
        XCTAssertTrue(toggledCompact)
        XCTAssertTrue(toggledFocus)
        _ = framedCard.body

        var didReset = false
        let errorBanner = BoardOuterRimPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
