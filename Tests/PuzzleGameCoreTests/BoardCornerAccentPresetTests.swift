import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardCornerAccentPresetTests: XCTestCase {
    func testSnapshotOpacityGuardsAndStatusLabels() {
        let defaultSnapshot = BoardCornerAccentPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .roundedBrackets)
        XCTAssertTrue(defaultSnapshot.tintWithTheme)
        XCTAssertFalse(defaultSnapshot.emphasizeOnHighScore)
        XCTAssertTrue(defaultSnapshot.isVisible)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isHighScoreRun: false), 0.6, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isHighScoreRun: true), 0.6, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Rounded Brackets (themed)")

        let none = BoardCornerAccentPresetSnapshot(
            style: .none,
            tintWithTheme: true,
            emphasizeOnHighScore: true
        )
        XCTAssertFalse(none.isVisible)
        XCTAssertEqual(none.effectiveOpacity(isHighScoreRun: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(none.statusLabel, "None")

        let boosted = BoardCornerAccentPresetSnapshot(
            style: .chamferedPlates,
            tintWithTheme: false,
            emphasizeOnHighScore: true
        )
        XCTAssertEqual(boosted.effectiveOpacity(isHighScoreRun: false), 0.85, accuracy: 0.0001)
        XCTAssertEqual(boosted.effectiveOpacity(isHighScoreRun: true), 1.0, accuracy: 0.0001)
        XCTAssertEqual(boosted.statusLabel, "Chamfered Plates (high-score-boost)")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardCornerAccentPresetController()
        XCTAssertFalse(controller.selectStyle(.roundedBrackets))
        XCTAssertFalse(controller.setTintWithTheme(true))
        XCTAssertFalse(controller.setEmphasizeOnHighScore(false))

        XCTAssertTrue(controller.selectStyle(.hairlineTicks))
        XCTAssertTrue(controller.setEmphasizeOnHighScore(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Hairline Ticks (themed, high-score-boost)")

        XCTAssertTrue(controller.selectStyle(.none))
        XCTAssertFalse(controller.setTintWithTheme(false))
        XCTAssertFalse(controller.setEmphasizeOnHighScore(false))
        XCTAssertTrue(controller.snapshot.tintWithTheme)
        XCTAssertTrue(controller.snapshot.emphasizeOnHighScore)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardCornerAccentPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_corner_accent_preset.v1"

        let store = UserDefaultsBoardCornerAccentPresetStore(userDefaults: defaults, key: key)
        let controller = BoardCornerAccentPresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.chamferedPlates))
        XCTAssertTrue(controller.setTintWithTheme(false))

        let reloaded = BoardCornerAccentPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .chamferedPlates)
        XCTAssertFalse(reloaded.snapshot.tintWithTheme)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardCornerAccentPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.none))
        XCTAssertFalse(corrupted.setTintWithTheme(true))
        XCTAssertFalse(corrupted.setEmphasizeOnHighScore(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardCornerAccentPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardCornerAccentPresetStore: BoardCornerAccentPresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardCornerAccentPresetSnapshot()

            func load() throws -> BoardCornerAccentPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardCornerAccentPresetSnapshot) throws {
                throw BoardCornerAccentPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardCornerAccentPresetStore()
        let controller = BoardCornerAccentPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.hairlineTicks))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardCornerAccentPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let noneCard = BoardCornerAccentPresetCardView(
            snapshot: BoardCornerAccentPresetSnapshot(style: .none, tintWithTheme: true, emphasizeOnHighScore: true)
        )
        XCTAssertEqual(noneCard.visualState, .hidden)
        XCTAssertEqual(noneCard.themeTintButtonLabel, "Theme Tint: Disabled")
        XCTAssertEqual(noneCard.highScoreBoostButtonLabel, "High-Score Boost: Disabled")
        XCTAssertEqual(noneCard.accessibilitySummary, "Board corner accents: None")
        _ = noneCard.body

        let subtleCard = BoardCornerAccentPresetCardView(
            snapshot: BoardCornerAccentPresetSnapshot(style: .hairlineTicks, tintWithTheme: true, emphasizeOnHighScore: false)
        )
        XCTAssertEqual(subtleCard.visualState, .subtle)
        XCTAssertEqual(subtleCard.themeTintButtonLabel, "Theme Tint: On")
        XCTAssertEqual(subtleCard.highScoreBoostButtonLabel, "High-Score Boost: Off")
        _ = subtleCard.body

        var selectedStyle: BoardCornerAccentStyle?
        var toggledTint = false
        var toggledBoost = false
        let expressiveCard = BoardCornerAccentPresetCardView(
            snapshot: BoardCornerAccentPresetSnapshot(style: .chamferedPlates, tintWithTheme: true, emphasizeOnHighScore: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleTintWithTheme: { toggledTint = true },
            onToggleEmphasizeOnHighScore: { toggledBoost = true }
        )
        XCTAssertEqual(expressiveCard.visualState, .expressive)
        XCTAssertEqual(expressiveCard.themeTintButtonLabel, "Theme Tint: On")
        XCTAssertEqual(expressiveCard.highScoreBoostButtonLabel, "High-Score Boost: On")
        XCTAssertTrue(expressiveCard.accessibilitySummary.contains("Tinted with active theme"))
        XCTAssertTrue(expressiveCard.accessibilitySummary.contains("Emphasized on high-score runs"))
        expressiveCard.onSelectStyle?(.roundedBrackets)
        expressiveCard.onToggleTintWithTheme?()
        expressiveCard.onToggleEmphasizeOnHighScore?()
        XCTAssertEqual(selectedStyle, .roundedBrackets)
        XCTAssertTrue(toggledTint)
        XCTAssertTrue(toggledBoost)
        _ = expressiveCard.body

        var didReset = false
        let errorBanner = BoardCornerAccentPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
