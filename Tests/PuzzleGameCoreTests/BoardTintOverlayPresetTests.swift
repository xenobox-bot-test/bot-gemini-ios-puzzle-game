import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardTintOverlayPresetTests: XCTestCase {
    func testSnapshotOpacityGuardsAndStatusLabels() {
        let defaultSnapshot = BoardTintOverlayPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.strength, .whisper)
        XCTAssertTrue(defaultSnapshot.followSystemAppearance)
        XCTAssertTrue(defaultSnapshot.pauseWhenGameOver)
        XCTAssertTrue(defaultSnapshot.isVisible)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isDarkMode: false, isGameOver: false), 0.06, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isDarkMode: true, isGameOver: false), 0.045, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isDarkMode: false, isGameOver: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Whisper (auto-appearance, game-over-clear)")

        let none = BoardTintOverlayPresetSnapshot(
            strength: .none,
            followSystemAppearance: true,
            pauseWhenGameOver: true
        )
        XCTAssertFalse(none.isVisible)
        XCTAssertEqual(none.effectiveOpacity(isDarkMode: false, isGameOver: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(none.statusLabel, "None")

        let vividPlain = BoardTintOverlayPresetSnapshot(
            strength: .vivid,
            followSystemAppearance: false,
            pauseWhenGameOver: false
        )
        XCTAssertEqual(vividPlain.effectiveOpacity(isDarkMode: true, isGameOver: true), 0.24, accuracy: 0.0001)
        XCTAssertEqual(vividPlain.statusLabel, "Vivid")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardTintOverlayPresetController()
        XCTAssertFalse(controller.selectStrength(.whisper))
        XCTAssertFalse(controller.setFollowSystemAppearance(true))
        XCTAssertFalse(controller.setPauseWhenGameOver(true))

        XCTAssertTrue(controller.selectStrength(.mild))
        XCTAssertTrue(controller.setPauseWhenGameOver(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Mild (auto-appearance)")

        XCTAssertTrue(controller.selectStrength(.none))
        XCTAssertFalse(controller.setFollowSystemAppearance(false))
        XCTAssertFalse(controller.setPauseWhenGameOver(true))
        XCTAssertTrue(controller.snapshot.followSystemAppearance)
        XCTAssertFalse(controller.snapshot.pauseWhenGameOver)

        XCTAssertTrue(controller.selectStrength(.noticeable))
        XCTAssertTrue(controller.setFollowSystemAppearance(false))
        XCTAssertFalse(controller.snapshot.followSystemAppearance)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardTintOverlayPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_tint_overlay_preset.v1"

        let store = UserDefaultsBoardTintOverlayPresetStore(userDefaults: defaults, key: key)
        let controller = BoardTintOverlayPresetController(store: store)
        XCTAssertTrue(controller.selectStrength(.vivid))
        XCTAssertTrue(controller.setFollowSystemAppearance(false))

        let reloaded = BoardTintOverlayPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.strength, .vivid)
        XCTAssertFalse(reloaded.snapshot.followSystemAppearance)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardTintOverlayPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStrength(.none))
        XCTAssertFalse(corrupted.setFollowSystemAppearance(true))
        XCTAssertFalse(corrupted.setPauseWhenGameOver(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardTintOverlayPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardTintOverlayPresetStore: BoardTintOverlayPresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardTintOverlayPresetSnapshot()

            func load() throws -> BoardTintOverlayPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardTintOverlayPresetSnapshot) throws {
                throw BoardTintOverlayPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardTintOverlayPresetStore()
        let controller = BoardTintOverlayPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStrength(.mild))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardTintOverlayPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let noneCard = BoardTintOverlayPresetCardView(
            snapshot: BoardTintOverlayPresetSnapshot(strength: .none, followSystemAppearance: true, pauseWhenGameOver: true)
        )
        XCTAssertEqual(noneCard.visualState, .clear)
        XCTAssertEqual(noneCard.appearanceButtonLabel, "Auto Appearance: Disabled")
        XCTAssertEqual(noneCard.gameOverButtonLabel, "Clear on Game Over: Disabled")
        XCTAssertEqual(noneCard.accessibilitySummary, "Board tint overlay: None")
        _ = noneCard.body

        let softCard = BoardTintOverlayPresetCardView(
            snapshot: BoardTintOverlayPresetSnapshot(strength: .whisper, followSystemAppearance: true, pauseWhenGameOver: false)
        )
        XCTAssertEqual(softCard.visualState, .soft)
        XCTAssertEqual(softCard.appearanceButtonLabel, "Auto Appearance: On")
        XCTAssertEqual(softCard.gameOverButtonLabel, "Clear on Game Over: Off")
        _ = softCard.body

        var selectedStrength: BoardTintOverlayStrength?
        var toggledAppearance = false
        var toggledGameOver = false
        let vividCard = BoardTintOverlayPresetCardView(
            snapshot: BoardTintOverlayPresetSnapshot(strength: .vivid, followSystemAppearance: true, pauseWhenGameOver: true),
            onSelectStrength: { selectedStrength = $0 },
            onToggleFollowSystemAppearance: { toggledAppearance = true },
            onTogglePauseWhenGameOver: { toggledGameOver = true }
        )
        XCTAssertEqual(vividCard.visualState, .vibrant)
        XCTAssertEqual(vividCard.appearanceButtonLabel, "Auto Appearance: On")
        XCTAssertEqual(vividCard.gameOverButtonLabel, "Clear on Game Over: On")
        XCTAssertTrue(vividCard.accessibilitySummary.contains("Adapts to system appearance"))
        XCTAssertTrue(vividCard.accessibilitySummary.contains("Clears when game ends"))
        vividCard.onSelectStrength?(.mild)
        vividCard.onToggleFollowSystemAppearance?()
        vividCard.onTogglePauseWhenGameOver?()
        XCTAssertEqual(selectedStrength, .mild)
        XCTAssertTrue(toggledAppearance)
        XCTAssertTrue(toggledGameOver)
        _ = vividCard.body

        var didReset = false
        let errorBanner = BoardTintOverlayPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
