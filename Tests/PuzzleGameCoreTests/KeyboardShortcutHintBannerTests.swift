import Foundation
import XCTest
@testable import PuzzleGameCore

final class KeyboardShortcutHintBannerTests: XCTestCase {
    func testSnapshotClampingAndControllerTransitions() {
        let clamped = KeyboardShortcutHintBannerSnapshot(dismissedCount: -3)
        XCTAssertEqual(clamped.dismissedCount, 0)

        let controller = KeyboardShortcutHintBannerController()
        XCTAssertEqual(controller.snapshot, KeyboardShortcutHintBannerSnapshot())
        XCTAssertFalse(controller.selectLayout(.arrows))
        XCTAssertFalse(controller.show())

        XCTAssertTrue(controller.selectLayout(.wasd))
        XCTAssertEqual(controller.snapshot.statusLabel, "Keys: W A S D")
        XCTAssertTrue(controller.dismiss())
        XCTAssertFalse(controller.snapshot.isVisible)
        XCTAssertEqual(controller.snapshot.dismissedCount, 1)
        XCTAssertFalse(controller.dismiss())

        XCTAssertTrue(controller.show())
        XCTAssertTrue(controller.snapshot.isVisible)
        XCTAssertEqual(controller.snapshot.dismissedCount, 1)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "KeyboardShortcutHintBannerTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.keyboard_shortcut_hint_banner.v1"

        let store = UserDefaultsKeyboardShortcutHintBannerStore(userDefaults: defaults, key: key)
        let controller = KeyboardShortcutHintBannerController(store: store)
        XCTAssertTrue(controller.selectLayout(.vim))
        XCTAssertTrue(controller.dismiss())

        let reloaded = KeyboardShortcutHintBannerController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.layout, .vim)
        XCTAssertFalse(reloaded.snapshot.isVisible)
        XCTAssertEqual(reloaded.snapshot.dismissedCount, 1)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"isVisible":true,"layout":"dvorak","dismissedCount":0}"#.utf8),
            Data(#"{"isVisible":true,"layout":"arrows","dismissedCount":-1}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = KeyboardShortcutHintBannerController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectLayout(.wasd))
            XCTAssertFalse(corrupted.dismiss())
            XCTAssertFalse(corrupted.show())
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, KeyboardShortcutHintBannerSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorView() {
        var selectedLayout: KeyboardShortcutHintLayout?
        var didDismiss = false
        let visibleCard = KeyboardShortcutHintBannerCardView(
            snapshot: KeyboardShortcutHintBannerSnapshot(isVisible: true, layout: .arrows),
            onSelectLayout: { selectedLayout = $0 },
            onDismiss: { didDismiss = true }
        )
        XCTAssertEqual(visibleCard.visualState, .visible)
        XCTAssertTrue(visibleCard.accessibilitySummary.contains("Arrows"))
        visibleCard.onSelectLayout?(.wasd)
        visibleCard.onDismiss?()
        XCTAssertEqual(selectedLayout, .wasd)
        XCTAssertTrue(didDismiss)
        _ = visibleCard.body

        var didShow = false
        let hiddenCard = KeyboardShortcutHintBannerCardView(
            snapshot: KeyboardShortcutHintBannerSnapshot(isVisible: false),
            onShow: { didShow = true }
        )
        XCTAssertEqual(hiddenCard.visualState, .hidden)
        hiddenCard.onShow?()
        XCTAssertTrue(didShow)
        _ = hiddenCard.body

        let errorView = KeyboardShortcutHintBannerErrorView(error: .corruptedData, onReset: {})
        _ = errorView.body
    }
    #endif
}
