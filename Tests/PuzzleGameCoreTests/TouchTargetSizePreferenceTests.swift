import Foundation
import XCTest
@testable import PuzzleGameCore

final class TouchTargetSizePreferenceTests: XCTestCase {
    func testOptionsSnapshotAndControllerTransitions() {
        XCTAssertLessThan(TouchTargetSizeOption.compact.minimumPoints, TouchTargetSizeOption.regular.minimumPoints)
        XCTAssertLessThan(TouchTargetSizeOption.regular.minimumPoints, TouchTargetSizeOption.large.minimumPoints)

        let controller = TouchTargetSizePreferenceController()
        XCTAssertEqual(controller.snapshot, TouchTargetSizePreferenceSnapshot())
        XCTAssertEqual(controller.snapshot.statusLabel, "Regular (44pt)")
        XCTAssertFalse(controller.selectSizeOption(.regular))
        XCTAssertFalse(controller.setExpandSwipeMargins(false))

        XCTAssertTrue(controller.selectSizeOption(.large))
        XCTAssertEqual(controller.snapshot.statusLabel, "Large (52pt)")
        XCTAssertTrue(controller.setExpandSwipeMargins(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Large (52pt) + margins")
        XCTAssertTrue(controller.selectSizeOption(.compact))
        XCTAssertEqual(controller.snapshot.statusLabel, "Compact (40pt) + margins")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TouchTargetSizePreferenceTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.touch_target_size_preference.v1"

        let store = UserDefaultsTouchTargetSizePreferenceStore(userDefaults: defaults, key: key)
        let controller = TouchTargetSizePreferenceController(store: store)
        XCTAssertTrue(controller.selectSizeOption(.large))
        XCTAssertTrue(controller.setExpandSwipeMargins(true))

        let reloaded = TouchTargetSizePreferenceController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.sizeOption, .large)
        XCTAssertTrue(reloaded.snapshot.expandSwipeMargins)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"sizeOption":"huge","expandSwipeMargins":true}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = TouchTargetSizePreferenceController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectSizeOption(.compact))
            XCTAssertFalse(corrupted.setExpandSwipeMargins(false))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, TouchTargetSizePreferenceSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let compactCard = TouchTargetSizePreferenceCardView(
            snapshot: TouchTargetSizePreferenceSnapshot(sizeOption: .compact)
        )
        XCTAssertEqual(compactCard.visualState, .compact)
        _ = compactCard.body

        var selectedOption: TouchTargetSizeOption?
        var toggledMargins = false
        let largeCard = TouchTargetSizePreferenceCardView(
            snapshot: TouchTargetSizePreferenceSnapshot(sizeOption: .large, expandSwipeMargins: true),
            onSelectOption: { selectedOption = $0 },
            onToggleExpandMargins: { toggledMargins = true }
        )
        XCTAssertEqual(largeCard.visualState, .large)
        XCTAssertTrue(largeCard.accessibilitySummary.contains("Expanded swipe margins"))
        largeCard.onSelectOption?(.regular)
        largeCard.onToggleExpandMargins?()
        XCTAssertEqual(selectedOption, .regular)
        XCTAssertTrue(toggledMargins)
        _ = largeCard.body

        let errorBanner = TouchTargetSizePreferenceErrorBannerView(error: .corruptedData, onReset: {})
        _ = errorBanner.body
    }
    #endif
}
