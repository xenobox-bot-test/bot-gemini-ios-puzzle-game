import XCTest
@testable import PuzzleGameCore

final class ComboBonusBannerTests: XCTestCase {
    func testRecordDismissAndClearPreserveBestCombo() {
        let controller = ComboBonusBannerController(store: InMemoryComboBonusBannerStore())
        XCTAssertFalse(controller.snapshot.hasActiveBanner)
        XCTAssertEqual(controller.snapshot.label, "No active combo")

        XCTAssertFalse(controller.recordCombo(count: -1, bonusPoints: 10))
        XCTAssertFalse(controller.recordCombo(count: 2, bonusPoints: -5))

        XCTAssertTrue(controller.recordCombo(count: 1, bonusPoints: 10))
        XCTAssertFalse(controller.snapshot.hasActiveBanner)
        XCTAssertEqual(controller.snapshot.bestComboCount, 1)
        XCTAssertEqual(controller.snapshot.bonusPoints, 0)

        XCTAssertTrue(controller.recordCombo(count: 3, bonusPoints: 120))
        XCTAssertTrue(controller.snapshot.hasActiveBanner)
        XCTAssertEqual(controller.snapshot.label, "Combo x3")
        XCTAssertEqual(controller.snapshot.bestComboCount, 3)
        XCTAssertEqual(controller.snapshot.bonusPoints, 120)

        XCTAssertTrue(controller.dismissBanner())
        XCTAssertFalse(controller.snapshot.isBannerVisible)
        XCTAssertFalse(controller.dismissBanner())

        XCTAssertTrue(controller.clearActiveCombo())
        XCTAssertEqual(controller.snapshot.activeComboCount, 0)
        XCTAssertEqual(controller.snapshot.bonusPoints, 0)
        XCTAssertEqual(controller.snapshot.bestComboCount, 3)
        XCTAssertFalse(controller.clearActiveCombo())
    }

    func testUserDefaultsPersistenceAndCorruptedDataGuards() {
        let suiteName = "ComboBonusBannerTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.combo_bonus_banner"
        let store = UserDefaultsComboBonusBannerStore(userDefaults: defaults, key: key)
        let first = ComboBonusBannerController(store: store)
        XCTAssertTrue(first.recordCombo(count: 4, bonusPoints: 200))

        let reloaded = ComboBonusBannerController(store: store)
        XCTAssertEqual(reloaded.snapshot.activeComboCount, 4)
        XCTAssertEqual(reloaded.snapshot.bestComboCount, 4)
        XCTAssertEqual(reloaded.snapshot.bonusPoints, 200)
        XCTAssertTrue(reloaded.snapshot.isBannerVisible)

        let invalidBest = Data(#"{"activeComboCount":4,"bestComboCount":2,"bonusPoints":100,"isBannerVisible":true}"#.utf8)
        defaults.set(invalidBest, forKey: key)
        let corrupted = ComboBonusBannerController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.recordCombo(count: 2, bonusPoints: 50))
        XCTAssertFalse(corrupted.dismissBanner())
        XCTAssertFalse(corrupted.clearActiveCombo())
        XCTAssertEqual(defaults.data(forKey: key), invalidBest)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, ComboBonusBannerSnapshot())
    }

    func testNoOpRecordComboSkipsSaveAndPreservesLastError() {
        final class CountingComboBonusBannerStore: ComboBonusBannerStore {
            var stored = ComboBonusBannerSnapshot()
            var saveCount = 0
            var shouldThrowOnSave = false

            func load() throws -> ComboBonusBannerSnapshot {
                stored
            }

            func save(_ snapshot: ComboBonusBannerSnapshot) throws {
                saveCount += 1
                if shouldThrowOnSave {
                    throw ComboBonusBannerError.saveFailed
                }
                stored = snapshot
            }

            func clear() {
                stored = ComboBonusBannerSnapshot()
                shouldThrowOnSave = false
            }
        }

        let store = CountingComboBonusBannerStore()
        let controller = ComboBonusBannerController(store: store)
        XCTAssertFalse(controller.recordCombo(count: 0, bonusPoints: 0))
        XCTAssertEqual(store.saveCount, 0)

        store.shouldThrowOnSave = true
        XCTAssertFalse(controller.recordCombo(count: 3, bonusPoints: 120))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCount, 1)

        store.shouldThrowOnSave = false
        XCTAssertFalse(controller.recordCombo(count: 0, bonusPoints: 0))
        XCTAssertEqual(store.saveCount, 1)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.recordCombo(count: 3, bonusPoints: 120))
        XCTAssertEqual(store.saveCount, 2)
        XCTAssertNil(controller.lastError)

        XCTAssertFalse(controller.recordCombo(count: 3, bonusPoints: 120))
        XCTAssertEqual(store.saveCount, 2)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardAndErrorBannerVisualStatesAndAccessibilityStrings() {
        let hidden = ComboBonusBannerCardView(snapshot: ComboBonusBannerSnapshot())
        XCTAssertEqual(hidden.visualState, .hidden)
        XCTAssertEqual(hidden.accessibilitySummary, "No combo bonus yet")
        XCTAssertEqual(hidden.accessibilityHintText, "Chain consecutive merges to earn combo bonus points.")
        _ = hidden.body

        let active = ComboBonusBannerCardView(
            snapshot: ComboBonusBannerSnapshot(
                activeComboCount: 3,
                bestComboCount: 3,
                bonusPoints: 120,
                isBannerVisible: true
            ),
            onDismiss: {}
        )
        XCTAssertEqual(active.visualState, .active)
        XCTAssertEqual(active.accessibilitySummary, "Combo times 3, plus 120 bonus points")
        XCTAssertEqual(active.accessibilityHintText, "Activate Dismiss to hide this combo bonus banner.")
        _ = active.body

        let bestOnly = ComboBonusBannerCardView(
            snapshot: ComboBonusBannerSnapshot(
                activeComboCount: 0,
                bestComboCount: 5,
                bonusPoints: 0,
                isBannerVisible: false
            )
        )
        XCTAssertEqual(bestOnly.visualState, .bestOnly)
        XCTAssertEqual(bestOnly.accessibilitySummary, "Best combo times 5")
        _ = bestOnly.body

        let banner = ComboBonusBannerErrorBannerView(error: .corruptedData, onReset: {})
        _ = banner.body
    }
    #endif
}
