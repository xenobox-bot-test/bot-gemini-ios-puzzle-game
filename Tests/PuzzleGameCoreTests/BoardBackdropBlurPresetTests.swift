import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardBackdropBlurPresetTests: XCTestCase {
    func testSnapshotBlurRadiusGuardsAndStatusLabels() {
        let defaultSnapshot = BoardBackdropBlurPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .soft)
        XCTAssertTrue(defaultSnapshot.respectReduceTransparency)
        XCTAssertFalse(defaultSnapshot.tintWithThemeColor)
        XCTAssertEqual(defaultSnapshot.effectiveBlurRadius(reduceTransparencyEnabled: false), 4.0)
        XCTAssertEqual(defaultSnapshot.effectiveBlurRadius(reduceTransparencyEnabled: true), 0.0)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Soft (transparency-safe)")

        let off = BoardBackdropBlurPresetSnapshot(
            style: .off,
            respectReduceTransparency: true,
            tintWithThemeColor: true
        )
        XCTAssertFalse(off.isEnabled)
        XCTAssertEqual(off.effectiveBlurRadius(reduceTransparencyEnabled: false), 0.0)
        XCTAssertEqual(off.statusLabel, "Off")

        let deep = BoardBackdropBlurPresetSnapshot(
            style: .deep,
            respectReduceTransparency: false,
            tintWithThemeColor: true
        )
        XCTAssertEqual(deep.effectiveBlurRadius(reduceTransparencyEnabled: true), 18.0)
        XCTAssertEqual(deep.statusLabel, "Deep (tinted)")

        let plainFrosted = BoardBackdropBlurPresetSnapshot(
            style: .frosted,
            respectReduceTransparency: false,
            tintWithThemeColor: false
        )
        XCTAssertEqual(plainFrosted.effectiveBlurRadius(reduceTransparencyEnabled: false), 10.0)
        XCTAssertEqual(plainFrosted.statusLabel, "Frosted")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardBackdropBlurPresetController()
        XCTAssertFalse(controller.selectStyle(.soft))
        XCTAssertFalse(controller.setRespectReduceTransparency(true))
        XCTAssertFalse(controller.setTintWithThemeColor(false))

        XCTAssertTrue(controller.selectStyle(.frosted))
        XCTAssertTrue(controller.setTintWithThemeColor(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Frosted (transparency-safe, tinted)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setRespectReduceTransparency(false))
        XCTAssertFalse(controller.setTintWithThemeColor(false))
        XCTAssertTrue(controller.snapshot.respectReduceTransparency)
        XCTAssertTrue(controller.snapshot.tintWithThemeColor)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardBackdropBlurPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_backdrop_blur_preset.v1"

        let store = UserDefaultsBoardBackdropBlurPresetStore(userDefaults: defaults, key: key)
        let controller = BoardBackdropBlurPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.deep))
        XCTAssertTrue(controller.setRespectReduceTransparency(false))

        let reloaded = BoardBackdropBlurPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .deep)
        XCTAssertFalse(reloaded.snapshot.respectReduceTransparency)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardBackdropBlurPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setRespectReduceTransparency(true))
        XCTAssertFalse(corrupted.setTintWithThemeColor(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardBackdropBlurPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardBackdropBlurPresetStore: BoardBackdropBlurPresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardBackdropBlurPresetSnapshot()

            func load() throws -> BoardBackdropBlurPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardBackdropBlurPresetSnapshot) throws {
                throw BoardBackdropBlurPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardBackdropBlurPresetStore()
        let controller = BoardBackdropBlurPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.deep))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardBackdropBlurPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = BoardBackdropBlurPresetCardView(
            snapshot: BoardBackdropBlurPresetSnapshot(style: .off, respectReduceTransparency: true, tintWithThemeColor: true)
        )
        XCTAssertEqual(offCard.visualState, .clear)
        XCTAssertEqual(offCard.transparencySafeButtonLabel, "Transparency-Safe: Disabled")
        XCTAssertEqual(offCard.themeTintButtonLabel, "Theme Tint: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board backdrop blur: Off")
        _ = offCard.body

        let softCard = BoardBackdropBlurPresetCardView(
            snapshot: BoardBackdropBlurPresetSnapshot(style: .soft)
        )
        XCTAssertEqual(softCard.visualState, .lightBlur)
        XCTAssertEqual(softCard.transparencySafeButtonLabel, "Transparency-Safe: On")
        XCTAssertEqual(softCard.themeTintButtonLabel, "Theme Tint: Off")
        _ = softCard.body

        var selectedStyle: BoardBackdropBlurOption?
        var toggledTransparency = false
        var toggledTint = false
        let frostedCard = BoardBackdropBlurPresetCardView(
            snapshot: BoardBackdropBlurPresetSnapshot(style: .frosted, respectReduceTransparency: true, tintWithThemeColor: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleRespectReduceTransparency: { toggledTransparency = true },
            onToggleTintWithThemeColor: { toggledTint = true }
        )
        XCTAssertEqual(frostedCard.visualState, .heavyBlur)
        XCTAssertEqual(frostedCard.transparencySafeButtonLabel, "Transparency-Safe: On")
        XCTAssertEqual(frostedCard.themeTintButtonLabel, "Theme Tint: On")
        XCTAssertTrue(frostedCard.accessibilitySummary.contains("Reduce Transparency respected"))
        XCTAssertTrue(frostedCard.accessibilitySummary.contains("Theme color tint enabled"))
        frostedCard.onSelectStyle?(.deep)
        frostedCard.onToggleRespectReduceTransparency?()
        frostedCard.onToggleTintWithThemeColor?()
        XCTAssertEqual(selectedStyle, .deep)
        XCTAssertTrue(toggledTransparency)
        XCTAssertTrue(toggledTint)
        _ = frostedCard.body

        var didReset = false
        let errorBanner = BoardBackdropBlurPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
