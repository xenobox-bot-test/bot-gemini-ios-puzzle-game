import Foundation
import XCTest
@testable import PuzzleGameCore

final class UndoConfirmGuardTests: XCTestCase {
    func testSnapshotDecisionRulesAndFallbacks() {
        let defaultSnapshot = UndoConfirmGuardSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.minimumScoreThreshold, 1000)
        XCTAssertFalse(defaultSnapshot.confirmEvenOnFirstUndo)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Score ≥ 1000")

        XCTAssertFalse(defaultSnapshot.shouldConfirmUndo(currentScore: 999))
        XCTAssertTrue(defaultSnapshot.shouldConfirmUndo(currentScore: 1000))
        XCTAssertFalse(defaultSnapshot.shouldConfirmUndo(currentScore: -50))

        let fallbackSnapshot = UndoConfirmGuardSnapshot(minimumScoreThreshold: 777)
        XCTAssertEqual(fallbackSnapshot.minimumScoreThreshold, UndoConfirmGuardSnapshot.defaultMinimumScoreThreshold)

        let firstUndoSnapshot = UndoConfirmGuardSnapshot(
            isEnabled: true,
            minimumScoreThreshold: 2000,
            confirmEvenOnFirstUndo: true
        )
        XCTAssertTrue(firstUndoSnapshot.shouldConfirmUndo(currentScore: 10, undoCountInGame: 0))
        XCTAssertFalse(firstUndoSnapshot.shouldConfirmUndo(currentScore: 10, undoCountInGame: 1))
        XCTAssertTrue(firstUndoSnapshot.shouldConfirmUndo(currentScore: 2000, undoCountInGame: 1))
        XCTAssertEqual(firstUndoSnapshot.statusLabel, "Score ≥ 2000 + first undo")

        let disabledSnapshot = UndoConfirmGuardSnapshot(isEnabled: false, minimumScoreThreshold: 0, confirmEvenOnFirstUndo: true)
        XCTAssertFalse(disabledSnapshot.shouldConfirmUndo(currentScore: 99999, undoCountInGame: 0))
        XCTAssertEqual(disabledSnapshot.statusLabel, "Off")
    }

    func testControllerTransitionsAndBoundaries() {
        let controller = UndoConfirmGuardController()
        XCTAssertFalse(controller.setEnabled(true))
        XCTAssertFalse(controller.selectMinimumScoreThreshold(1000))
        XCTAssertFalse(controller.selectMinimumScoreThreshold(1234))
        XCTAssertFalse(controller.setConfirmEvenOnFirstUndo(false))

        XCTAssertTrue(controller.selectMinimumScoreThreshold(0))
        XCTAssertEqual(controller.snapshot.statusLabel, "Always")
        XCTAssertTrue(controller.shouldConfirmUndo(currentScore: 0))

        XCTAssertTrue(controller.setConfirmEvenOnFirstUndo(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Always (first undo)")

        XCTAssertTrue(controller.setEnabled(false))
        XCTAssertFalse(controller.shouldConfirmUndo(currentScore: 5000, undoCountInGame: 0))
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "UndoConfirmGuardTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.undo_confirm_guard.v1"

        let store = UserDefaultsUndoConfirmGuardStore(userDefaults: defaults, key: key)
        let controller = UndoConfirmGuardController(store: store)
        XCTAssertTrue(controller.selectMinimumScoreThreshold(500))
        XCTAssertTrue(controller.setConfirmEvenOnFirstUndo(true))

        let reloaded = UndoConfirmGuardController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.minimumScoreThreshold, 500)
        XCTAssertTrue(reloaded.snapshot.confirmEvenOnFirstUndo)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"isEnabled":true,"minimumScoreThreshold":333,"confirmEvenOnFirstUndo":false}"#.utf8),
            Data(#"{"isEnabled":"yes","minimumScoreThreshold":1000,"confirmEvenOnFirstUndo":false}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = UndoConfirmGuardController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.setEnabled(false))
            XCTAssertFalse(corrupted.selectMinimumScoreThreshold(2000))
            XCTAssertFalse(corrupted.setConfirmEvenOnFirstUndo(true))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, UndoConfirmGuardSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let disabledCard = UndoConfirmGuardCardView(
            snapshot: UndoConfirmGuardSnapshot(isEnabled: false)
        )
        XCTAssertEqual(disabledCard.visualState, .disabled)
        _ = disabledCard.body

        var toggledEnabled = false
        var selectedThreshold: Int?
        var toggledFirstUndo = false
        let thresholdedCard = UndoConfirmGuardCardView(
            snapshot: UndoConfirmGuardSnapshot(isEnabled: true, minimumScoreThreshold: 1000, confirmEvenOnFirstUndo: true),
            onToggleEnabled: { toggledEnabled = true },
            onSelectThreshold: { selectedThreshold = $0 },
            onToggleConfirmFirstUndo: { toggledFirstUndo = true }
        )
        XCTAssertEqual(thresholdedCard.visualState, .thresholded)
        XCTAssertTrue(thresholdedCard.accessibilitySummary.contains("Confirm on first undo enabled"))
        thresholdedCard.onToggleEnabled?()
        thresholdedCard.onSelectThreshold?(5000)
        thresholdedCard.onToggleConfirmFirstUndo?()
        XCTAssertTrue(toggledEnabled)
        XCTAssertEqual(selectedThreshold, 5000)
        XCTAssertTrue(toggledFirstUndo)
        _ = thresholdedCard.body

        let alwaysCard = UndoConfirmGuardCardView(
            snapshot: UndoConfirmGuardSnapshot(isEnabled: true, minimumScoreThreshold: 0)
        )
        XCTAssertEqual(alwaysCard.visualState, .alwaysConfirm)
        _ = alwaysCard.body

        var didReset = false
        let errorBanner = UndoConfirmGuardErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
