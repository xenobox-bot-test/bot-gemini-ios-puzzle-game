import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardFrameGlowPresetTests: XCTestCase {
    func testSnapshotSpreadGuardsAndStatusLabels() {
        let defaultSnapshot = BoardFrameGlowPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.level, .dim)
        XCTAssertTrue(defaultSnapshot.tintWithTheme)
        XCTAssertTrue(defaultSnapshot.suppressInFocusMode)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.effectiveSpreadPoints(isFocusMode: false), 4.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveSpreadPoints(isFocusMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Dim (themed, focus-off)")

        let off = BoardFrameGlowPresetSnapshot(
            level: .off,
            tintWithTheme: true,
            suppressInFocusMode: true
        )
        XCTAssertFalse(off.isEnabled)
        XCTAssertEqual(off.effectiveSpreadPoints(isFocusMode: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(off.statusLabel, "Off")

        let vividPlain = BoardFrameGlowPresetSnapshot(
            level: .vivid,
            tintWithTheme: false,
            suppressInFocusMode: false
        )
        XCTAssertEqual(vividPlain.effectiveSpreadPoints(isFocusMode: true), 14.0, accuracy: 0.0001)
        XCTAssertEqual(vividPlain.statusLabel, "Vivid")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardFrameGlowPresetController()
        XCTAssertFalse(controller.selectLevel(.dim))
        XCTAssertFalse(controller.setTintWithTheme(true))
        XCTAssertFalse(controller.setSuppressInFocusMode(true))

        XCTAssertTrue(controller.selectLevel(.moderate))
        XCTAssertTrue(controller.setSuppressInFocusMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Moderate (themed)")

        XCTAssertTrue(controller.selectLevel(.off))
        XCTAssertFalse(controller.setTintWithTheme(false))
        XCTAssertFalse(controller.setSuppressInFocusMode(true))
        XCTAssertTrue(controller.snapshot.tintWithTheme)
        XCTAssertFalse(controller.snapshot.suppressInFocusMode)

        XCTAssertTrue(controller.selectLevel(.vivid))
        XCTAssertTrue(controller.setTintWithTheme(false))
        XCTAssertFalse(controller.snapshot.tintWithTheme)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardFrameGlowPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_frame_glow_preset.v1"

        let store = UserDefaultsBoardFrameGlowPresetStore(userDefaults: defaults, key: key)
        let controller = BoardFrameGlowPresetController(store: store)
        XCTAssertTrue(controller.selectLevel(.vivid))
        XCTAssertTrue(controller.setTintWithTheme(false))

        let reloaded = BoardFrameGlowPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.level, .vivid)
        XCTAssertFalse(reloaded.snapshot.tintWithTheme)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardFrameGlowPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectLevel(.off))
        XCTAssertFalse(corrupted.setTintWithTheme(true))
        XCTAssertFalse(corrupted.setSuppressInFocusMode(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardFrameGlowPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardFrameGlowPresetStore: BoardFrameGlowPresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardFrameGlowPresetSnapshot()

            func load() throws -> BoardFrameGlowPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardFrameGlowPresetSnapshot) throws {
                throw BoardFrameGlowPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardFrameGlowPresetStore()
        let controller = BoardFrameGlowPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectLevel(.moderate))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardFrameGlowPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = BoardFrameGlowPresetCardView(
            snapshot: BoardFrameGlowPresetSnapshot(level: .off, tintWithTheme: true, suppressInFocusMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.themeTintButtonLabel, "Theme Tint: Disabled")
        XCTAssertEqual(offCard.focusSuppressButtonLabel, "Focus Suppress: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board frame glow: Off")
        _ = offCard.body

        let gentleCard = BoardFrameGlowPresetCardView(
            snapshot: BoardFrameGlowPresetSnapshot(level: .dim, tintWithTheme: true, suppressInFocusMode: false)
        )
        XCTAssertEqual(gentleCard.visualState, .gentle)
        XCTAssertEqual(gentleCard.themeTintButtonLabel, "Theme Tint: On")
        XCTAssertEqual(gentleCard.focusSuppressButtonLabel, "Focus Suppress: Off")
        _ = gentleCard.body

        var selectedLevel: BoardFrameGlowLevel?
        var toggledTint = false
        var toggledSuppress = false
        let boldCard = BoardFrameGlowPresetCardView(
            snapshot: BoardFrameGlowPresetSnapshot(level: .vivid, tintWithTheme: true, suppressInFocusMode: true),
            onSelectLevel: { selectedLevel = $0 },
            onToggleTintWithTheme: { toggledTint = true },
            onToggleSuppressInFocusMode: { toggledSuppress = true }
        )
        XCTAssertEqual(boldCard.visualState, .bold)
        XCTAssertEqual(boldCard.themeTintButtonLabel, "Theme Tint: On")
        XCTAssertEqual(boldCard.focusSuppressButtonLabel, "Focus Suppress: On")
        XCTAssertTrue(boldCard.accessibilitySummary.contains("Tinted with active theme"))
        XCTAssertTrue(boldCard.accessibilitySummary.contains("Suppressed in focus mode"))
        boldCard.onSelectLevel?(.moderate)
        boldCard.onToggleTintWithTheme?()
        boldCard.onToggleSuppressInFocusMode?()
        XCTAssertEqual(selectedLevel, .moderate)
        XCTAssertTrue(toggledTint)
        XCTAssertTrue(toggledSuppress)
        _ = boldCard.body

        var didReset = false
        let errorBanner = BoardFrameGlowPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
