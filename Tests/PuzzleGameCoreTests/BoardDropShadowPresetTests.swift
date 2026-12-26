import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardDropShadowPresetTests: XCTestCase {
    func testSnapshotRadiusGuardsAndStatusLabels() {
        let defaultSnapshot = BoardDropShadowPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.depth, .soft)
        XCTAssertTrue(defaultSnapshot.softenInDarkMode)
        XCTAssertFalse(defaultSnapshot.tintWithBoardTheme)
        XCTAssertTrue(defaultSnapshot.hasShadow)
        XCTAssertEqual(defaultSnapshot.effectiveRadiusPoints(isDarkMode: false), 6.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveRadiusPoints(isDarkMode: true), 3.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Soft (dark-soft)")

        let none = BoardDropShadowPresetSnapshot(
            depth: .none,
            softenInDarkMode: true,
            tintWithBoardTheme: true
        )
        XCTAssertFalse(none.hasShadow)
        XCTAssertEqual(none.effectiveRadiusPoints(isDarkMode: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(none.statusLabel, "None")

        let elevatedPlain = BoardDropShadowPresetSnapshot(
            depth: .elevated,
            softenInDarkMode: false,
            tintWithBoardTheme: false
        )
        XCTAssertEqual(elevatedPlain.effectiveRadiusPoints(isDarkMode: true), 20.0, accuracy: 0.0001)
        XCTAssertEqual(elevatedPlain.statusLabel, "Elevated")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardDropShadowPresetController()
        XCTAssertFalse(controller.selectDepth(.soft))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertFalse(controller.setTintWithBoardTheme(false))

        XCTAssertTrue(controller.selectDepth(.ambient))
        XCTAssertTrue(controller.setTintWithBoardTheme(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Ambient (dark-soft, tinted)")

        XCTAssertTrue(controller.selectDepth(.none))
        XCTAssertFalse(controller.setSoftenInDarkMode(false))
        XCTAssertFalse(controller.setTintWithBoardTheme(false))
        XCTAssertTrue(controller.snapshot.softenInDarkMode)
        XCTAssertTrue(controller.snapshot.tintWithBoardTheme)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardDropShadowPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_drop_shadow_preset.v1"

        let store = UserDefaultsBoardDropShadowPresetStore(userDefaults: defaults, key: key)
        let controller = BoardDropShadowPresetController(store: store)
        XCTAssertTrue(controller.selectDepth(.elevated))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))

        let reloaded = BoardDropShadowPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.depth, .elevated)
        XCTAssertFalse(reloaded.snapshot.softenInDarkMode)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardDropShadowPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectDepth(.none))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(true))
        XCTAssertFalse(corrupted.setTintWithBoardTheme(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardDropShadowPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardDropShadowPresetStore: BoardDropShadowPresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardDropShadowPresetSnapshot()

            func load() throws -> BoardDropShadowPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardDropShadowPresetSnapshot) throws {
                throw BoardDropShadowPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardDropShadowPresetStore()
        let controller = BoardDropShadowPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectDepth(.ambient))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardDropShadowPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let noneCard = BoardDropShadowPresetCardView(
            snapshot: BoardDropShadowPresetSnapshot(depth: .none, softenInDarkMode: true, tintWithBoardTheme: true)
        )
        XCTAssertEqual(noneCard.visualState, .flat)
        XCTAssertEqual(noneCard.darkSoftButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(noneCard.themeTintButtonLabel, "Theme Tint: Disabled")
        XCTAssertEqual(noneCard.accessibilitySummary, "Board drop shadow: None")
        _ = noneCard.body

        let softCard = BoardDropShadowPresetCardView(
            snapshot: BoardDropShadowPresetSnapshot(depth: .soft, softenInDarkMode: true, tintWithBoardTheme: false)
        )
        XCTAssertEqual(softCard.visualState, .gentle)
        XCTAssertEqual(softCard.darkSoftButtonLabel, "Dark Soft: On")
        XCTAssertEqual(softCard.themeTintButtonLabel, "Theme Tint: Off")
        _ = softCard.body

        var selectedDepth: BoardDropShadowOption?
        var toggledDark = false
        var toggledTint = false
        let elevatedCard = BoardDropShadowPresetCardView(
            snapshot: BoardDropShadowPresetSnapshot(depth: .elevated, softenInDarkMode: true, tintWithBoardTheme: true),
            onSelectDepth: { selectedDepth = $0 },
            onToggleSoftenInDarkMode: { toggledDark = true },
            onToggleTintWithBoardTheme: { toggledTint = true }
        )
        XCTAssertEqual(elevatedCard.visualState, .lifted)
        XCTAssertEqual(elevatedCard.darkSoftButtonLabel, "Dark Soft: On")
        XCTAssertEqual(elevatedCard.themeTintButtonLabel, "Theme Tint: On")
        XCTAssertTrue(elevatedCard.accessibilitySummary.contains("Softened in dark mode"))
        XCTAssertTrue(elevatedCard.accessibilitySummary.contains("Tinted with board theme"))
        elevatedCard.onSelectDepth?(.ambient)
        elevatedCard.onToggleSoftenInDarkMode?()
        elevatedCard.onToggleTintWithBoardTheme?()
        XCTAssertEqual(selectedDepth, .ambient)
        XCTAssertTrue(toggledDark)
        XCTAssertTrue(toggledTint)
        _ = elevatedCard.body

        var didReset = false
        let errorBanner = BoardDropShadowPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
