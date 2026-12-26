import Foundation
import XCTest
@testable import PuzzleGameCore

final class ScorePopupStyleTests: XCTestCase {
    func testSnapshotFallbackDisplayRulesAndControllerTransitions() {
        let fallback = ScorePopupStyleSnapshot(minimumPointsToShow: 99)
        XCTAssertEqual(fallback.minimumPointsToShow, 4)
        XCTAssertTrue(fallback.shouldDisplayPopup(for: 4))
        XCTAssertFalse(fallback.shouldDisplayPopup(for: 2))

        let hidden = ScorePopupStyleSnapshot(style: .hidden, minimumPointsToShow: 4)
        XCTAssertFalse(hidden.shouldDisplayPopup(for: 128))
        XCTAssertEqual(hidden.statusLabel, "Score popups hidden")

        let controller = ScorePopupStyleController()
        XCTAssertFalse(controller.selectStyle(.classic))
        XCTAssertFalse(controller.setMinimumPointsToShow(3))
        XCTAssertFalse(controller.setMinimumPointsToShow(4))
        XCTAssertFalse(controller.setShowPlusSign(true))

        XCTAssertTrue(controller.selectStyle(.bold))
        XCTAssertTrue(controller.setMinimumPointsToShow(16))
        XCTAssertTrue(controller.setShowPlusSign(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Bold (16+ pts)")
        XCTAssertFalse(controller.snapshot.showPlusSign)
        XCTAssertGreaterThan(ScorePopupStyleOption.bold.scaleFactor, ScorePopupStyleOption.classic.scaleFactor)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "ScorePopupStyleTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.score_popup_style.v1"

        let store = UserDefaultsScorePopupStyleStore(userDefaults: defaults, key: key)
        let controller = ScorePopupStyleController(store: store)
        XCTAssertTrue(controller.selectStyle(.minimal))
        XCTAssertTrue(controller.setMinimumPointsToShow(32))

        let reloaded = ScorePopupStyleController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .minimal)
        XCTAssertEqual(reloaded.snapshot.minimumPointsToShow, 32)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"style":"sparkle","minimumPointsToShow":4,"showPlusSign":true}"#.utf8),
            Data(#"{"style":"classic","minimumPointsToShow":12,"showPlusSign":true}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = ScorePopupStyleController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectStyle(.hidden))
            XCTAssertFalse(corrupted.setMinimumPointsToShow(8))
            XCTAssertFalse(corrupted.setShowPlusSign(false))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, ScorePopupStyleSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let hiddenCard = ScorePopupStyleCardView(snapshot: ScorePopupStyleSnapshot(style: .hidden))
        XCTAssertEqual(hiddenCard.visualState, .hidden)
        XCTAssertTrue(hiddenCard.accessibilitySummary.contains("hidden"))
        _ = hiddenCard.body

        var selectedStyle: ScorePopupStyleOption?
        var selectedPoints: Int?
        var toggledPlus = false
        let visibleCard = ScorePopupStyleCardView(
            snapshot: ScorePopupStyleSnapshot(style: .bold, minimumPointsToShow: 16, showPlusSign: false),
            onSelectStyle: { selectedStyle = $0 },
            onSelectMinimumPoints: { selectedPoints = $0 },
            onTogglePlusSign: { toggledPlus = true }
        )
        XCTAssertEqual(visibleCard.visualState, .visible)
        XCTAssertTrue(visibleCard.accessibilitySummary.contains("without plus sign"))
        visibleCard.onSelectStyle?(.minimal)
        visibleCard.onSelectMinimumPoints?(32)
        visibleCard.onTogglePlusSign?()
        XCTAssertEqual(selectedStyle, .minimal)
        XCTAssertEqual(selectedPoints, 32)
        XCTAssertTrue(toggledPlus)
        _ = visibleCard.body

        let errorBanner = ScorePopupStyleErrorBannerView(error: .corruptedData, onReset: {})
        _ = errorBanner.body
    }
    #endif
}
