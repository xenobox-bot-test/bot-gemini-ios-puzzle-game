import Foundation
import XCTest
@testable import PuzzleGameCore

final class DailyStreakFreezeTests: XCTestCase {
    func testSnapshotClampsAndControllerAppliesAndGrantsCharges() {
        let clamped = DailyStreakFreezeSnapshot(
            availableCharges: 5,
            maxCharges: 2,
            usedCount: -1,
            lastFrozenDateKey: "  "
        )
        XCTAssertEqual(clamped.availableCharges, 2)
        XCTAssertEqual(clamped.maxCharges, 2)
        XCTAssertEqual(clamped.usedCount, 0)
        XCTAssertNil(clamped.lastFrozenDateKey)

        let controller = DailyStreakFreezeController()
        XCTAssertEqual(controller.snapshot.availableCharges, 1)
        XCTAssertTrue(controller.grantCharge())
        XCTAssertEqual(controller.snapshot.availableCharges, 2)
        XCTAssertFalse(controller.grantCharge())

        XCTAssertFalse(controller.applyFreeze(dateKey: "   "))
        XCTAssertTrue(controller.applyFreeze(dateKey: "2026-12-26"))
        XCTAssertEqual(controller.snapshot.availableCharges, 1)
        XCTAssertEqual(controller.snapshot.usedCount, 1)
        XCTAssertTrue(controller.snapshot.isActive(on: "2026-12-26"))
        XCTAssertFalse(controller.applyFreeze(dateKey: "2026-12-26"))

        XCTAssertTrue(controller.applyFreeze(dateKey: "2026-12-27"))
        XCTAssertEqual(controller.snapshot.availableCharges, 0)
        XCTAssertFalse(controller.applyFreeze(dateKey: "2026-12-28"))
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() throws {
        let suiteName = "DailyStreakFreezeTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.daily_streak_freeze.v1"

        let store = UserDefaultsDailyStreakFreezeStore(userDefaults: defaults, key: key)
        let controller = DailyStreakFreezeController(store: store)
        XCTAssertTrue(controller.applyFreeze(dateKey: "2026-12-26"))

        let reloaded = DailyStreakFreezeController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.availableCharges, 0)
        XCTAssertEqual(reloaded.snapshot.usedCount, 1)
        XCTAssertEqual(reloaded.snapshot.lastFrozenDateKey, "2026-12-26")

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"availableCharges":3,"maxCharges":2,"usedCount":0}"#.utf8),
            Data(#"{"availableCharges":0,"maxCharges":0,"usedCount":0}"#.utf8),
            Data(#"{"availableCharges":1,"maxCharges":2,"usedCount":-1}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = DailyStreakFreezeController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.applyFreeze(dateKey: "2026-12-29"))
            XCTAssertFalse(corrupted.grantCharge())
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, DailyStreakFreezeSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesAndErrorBanner() {
        let readyCard = DailyStreakFreezeCardView(
            snapshot: DailyStreakFreezeSnapshot(availableCharges: 1, maxCharges: 2),
            currentDateKey: "2026-12-26",
            onUseFreeze: {}
        )
        XCTAssertEqual(readyCard.visualState, .ready)
        _ = readyCard.body

        let activeCard = DailyStreakFreezeCardView(
            snapshot: DailyStreakFreezeSnapshot(
                availableCharges: 0,
                maxCharges: 2,
                usedCount: 1,
                lastFrozenDateKey: "2026-12-26"
            ),
            currentDateKey: "2026-12-26"
        )
        XCTAssertEqual(activeCard.visualState, .activeToday)
        XCTAssertTrue(activeCard.accessibilitySummary.contains("active today"))
        _ = activeCard.body

        let emptyCard = DailyStreakFreezeCardView(
            snapshot: DailyStreakFreezeSnapshot(availableCharges: 0, maxCharges: 2),
            currentDateKey: "2026-12-26"
        )
        XCTAssertEqual(emptyCard.visualState, .empty)
        _ = emptyCard.body

        let errorBanner = DailyStreakFreezeErrorBannerView(error: .corruptedData, onReset: {})
        _ = errorBanner.body
    }
    #endif
}
