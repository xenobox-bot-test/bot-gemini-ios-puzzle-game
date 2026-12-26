import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardThemeAccentPresetTests: XCTestCase {
    func testSnapshotHexCodesDarkBoostAndStatusLabels() {
        let defaultSnapshot = BoardThemeAccentPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.accent, .amber)
        XCTAssertTrue(defaultSnapshot.syncButtonsWithAccent)
        XCTAssertTrue(defaultSnapshot.boostContrastInDarkMode)
        XCTAssertEqual(defaultSnapshot.effectiveAccentHex(isDarkMode: false), "#F59E0B")
        XCTAssertEqual(defaultSnapshot.effectiveAccentHex(isDarkMode: true), "#FBBF24")
        XCTAssertEqual(defaultSnapshot.statusLabel, "Amber (buttons, dark-boost)")

        let plainOcean = BoardThemeAccentPresetSnapshot(
            accent: .ocean,
            syncButtonsWithAccent: false,
            boostContrastInDarkMode: false
        )
        XCTAssertEqual(plainOcean.effectiveAccentHex(isDarkMode: true), "#0EA5E9")
        XCTAssertEqual(plainOcean.statusLabel, "Ocean")

        let emerald = BoardThemeAccentPresetSnapshot(
            accent: .emerald,
            syncButtonsWithAccent: true,
            boostContrastInDarkMode: true
        )
        XCTAssertEqual(emerald.effectiveAccentHex(isDarkMode: true), "#34D399")

        let coral = BoardThemeAccentPresetSnapshot(
            accent: .coral,
            syncButtonsWithAccent: false,
            boostContrastInDarkMode: true
        )
        XCTAssertEqual(coral.effectiveAccentHex(isDarkMode: true), "#FB7185")
        XCTAssertEqual(coral.statusLabel, "Coral (dark-boost)")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardThemeAccentPresetController()
        XCTAssertFalse(controller.selectAccent(.amber))
        XCTAssertFalse(controller.setSyncButtonsWithAccent(true))
        XCTAssertFalse(controller.setBoostContrastInDarkMode(true))

        XCTAssertTrue(controller.selectAccent(.ocean))
        XCTAssertTrue(controller.setBoostContrastInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Ocean (buttons)")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardThemeAccentPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_theme_accent_preset.v1"

        let store = UserDefaultsBoardThemeAccentPresetStore(userDefaults: defaults, key: key)
        let controller = BoardThemeAccentPresetController(store: store)
        XCTAssertTrue(controller.selectAccent(.emerald))
        XCTAssertTrue(controller.setSyncButtonsWithAccent(false))

        let reloaded = BoardThemeAccentPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.accent, .emerald)
        XCTAssertFalse(reloaded.snapshot.syncButtonsWithAccent)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardThemeAccentPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectAccent(.coral))
        XCTAssertFalse(corrupted.setSyncButtonsWithAccent(true))
        XCTAssertFalse(corrupted.setBoostContrastInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardThemeAccentPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardThemeAccentPresetStore: BoardThemeAccentPresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardThemeAccentPresetSnapshot()

            func load() throws -> BoardThemeAccentPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardThemeAccentPresetSnapshot) throws {
                throw BoardThemeAccentPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardThemeAccentPresetStore()
        let controller = BoardThemeAccentPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectAccent(.coral))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardThemeAccentPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let amberCard = BoardThemeAccentPresetCardView(
            snapshot: BoardThemeAccentPresetSnapshot(accent: .amber, syncButtonsWithAccent: false, boostContrastInDarkMode: false)
        )
        XCTAssertEqual(amberCard.visualState, .warm)
        XCTAssertEqual(amberCard.accessibilitySummary, "Board theme accent: Amber")
        _ = amberCard.body

        let oceanCard = BoardThemeAccentPresetCardView(
            snapshot: BoardThemeAccentPresetSnapshot(accent: .ocean)
        )
        XCTAssertEqual(oceanCard.visualState, .cool)
        _ = oceanCard.body

        var selectedAccent: BoardThemeAccentOption?
        var toggledButtons = false
        var toggledBoost = false
        let coralCard = BoardThemeAccentPresetCardView(
            snapshot: BoardThemeAccentPresetSnapshot(accent: .coral, syncButtonsWithAccent: true, boostContrastInDarkMode: true),
            onSelectAccent: { selectedAccent = $0 },
            onToggleSyncButtonsWithAccent: { toggledButtons = true },
            onToggleBoostContrastInDarkMode: { toggledBoost = true }
        )
        XCTAssertEqual(coralCard.visualState, .vibrant)
        XCTAssertTrue(coralCard.accessibilitySummary.contains("Buttons synced with accent"))
        XCTAssertTrue(coralCard.accessibilitySummary.contains("Dark mode contrast boosted"))
        coralCard.onSelectAccent?(.emerald)
        coralCard.onToggleSyncButtonsWithAccent?()
        coralCard.onToggleBoostContrastInDarkMode?()
        XCTAssertEqual(selectedAccent, .emerald)
        XCTAssertTrue(toggledButtons)
        XCTAssertTrue(toggledBoost)
        _ = coralCard.body

        var didReset = false
        let errorBanner = BoardThemeAccentPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
