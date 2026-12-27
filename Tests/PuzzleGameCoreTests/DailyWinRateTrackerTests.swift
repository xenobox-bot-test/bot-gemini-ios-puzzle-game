import Foundation
import XCTest
@testable import PuzzleGameCore

final class DailyWinRateTrackerTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.daily.win.rate.tracker.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testRecordRunsDayRolloverStreaksAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.daily_win_rate_tracker.v1"
        let store = UserDefaultsDailyWinRateStore(userDefaults: defaults, key: key)
        let controller = DailyWinRateTrackerController(store: store)

        XCTAssertEqual(controller.snapshot.winRatePercent, 0)
        XCTAssertTrue(controller.recordRun(dateKey: "2026-12-27", didWin: true))
        XCTAssertTrue(controller.recordRun(dateKey: "2026-12-27", didWin: true))
        XCTAssertTrue(controller.recordRun(dateKey: "2026-12-27", didWin: false))
        XCTAssertEqual(controller.snapshot.runsPlayed, 3)
        XCTAssertEqual(controller.snapshot.runsWon, 2)
        XCTAssertEqual(controller.snapshot.winRatePercent, 67)
        XCTAssertEqual(controller.snapshot.currentWinStreak, 0)
        XCTAssertEqual(controller.snapshot.bestWinStreak, 2)

        XCTAssertTrue(controller.startNewDay(dateKey: "2026-12-28"))
        XCTAssertEqual(controller.snapshot.runsPlayed, 0)
        XCTAssertEqual(controller.snapshot.bestWinStreak, 2)

        XCTAssertTrue(controller.recordRun(dateKey: "2026-12-28", didWin: true))
        let reloaded = DailyWinRateTrackerController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.dateKey, "2026-12-28")
        XCTAssertEqual(reloaded.snapshot.runsPlayed, 1)
        XCTAssertEqual(reloaded.snapshot.currentWinStreak, 1)
        XCTAssertEqual(reloaded.snapshot.bestWinStreak, 2)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, DailyWinRateSnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testCorruptedDataAndInvalidDateKeyGuards() {
        let defaults = makeIsolatedDefaults()
        let key = "test.daily_win_rate_tracker.corrupt.v1"
        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"dateKey":"2026-12-27","runsPlayed":1,"runsWon":5,"currentWinStreak":0,"bestWinStreak":0}"#.utf8)
        ]

        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let store = UserDefaultsDailyWinRateStore(userDefaults: defaults, key: key)
            let controller = DailyWinRateTrackerController(store: store)
            XCTAssertEqual(controller.lastError, .corruptedData)
            XCTAssertFalse(controller.recordRun(dateKey: "2026-12-27", didWin: true))
            XCTAssertFalse(controller.startNewDay(dateKey: "2026-12-28"))
            XCTAssertEqual(controller.lastError, .corruptedData)
            XCTAssertEqual(defaults.data(forKey: key), payload)

            controller.reset()
            XCTAssertNil(controller.lastError)
            XCTAssertFalse(controller.recordRun(dateKey: "   ", didWin: true))
            XCTAssertEqual(controller.lastError, .invalidDateKey)
            XCTAssertFalse(controller.startNewDay(dateKey: ""))
            XCTAssertEqual(controller.lastError, .invalidDateKey)
        }
    }

    func testNoOpStartNewDaySkipsSaveAndPreservesLastError() {
        final class CountingStore: DailyWinRateStore {
            var stored = DailyWinRateSnapshot()
            var saveCalls = 0
            var saveError: Error?

            func load() throws -> DailyWinRateSnapshot {
                stored
            }

            func save(_ snapshot: DailyWinRateSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = DailyWinRateSnapshot()
                saveError = nil
            }
        }

        let store = CountingStore()
        let controller = DailyWinRateTrackerController(store: store)
        XCTAssertTrue(controller.startNewDay(dateKey: "2026-12-27"))
        XCTAssertEqual(store.saveCalls, 1)

        XCTAssertFalse(controller.startNewDay(dateKey: "2026-12-27"))
        XCTAssertEqual(store.saveCalls, 1)

        store.saveError = DailyWinRateError.saveFailed
        XCTAssertFalse(controller.recordRun(dateKey: "2026-12-27", didWin: true))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, 2)

        store.saveError = nil
        XCTAssertFalse(controller.startNewDay(dateKey: "2026-12-27"))
        XCTAssertEqual(store.saveCalls, 2)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.recordRun(dateKey: "2026-12-27", didWin: true))
        XCTAssertEqual(store.saveCalls, 3)
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardAndErrorBannerViews() {
        let idle = DailyWinRateCardView(snapshot: DailyWinRateSnapshot())
        XCTAssertEqual(idle.visualState, .idle)
        _ = idle.body

        let active = DailyWinRateCardView(snapshot: DailyWinRateSnapshot(dateKey: "2026-12-27", runsPlayed: 2, runsWon: 1, currentWinStreak: 1, bestWinStreak: 1))
        XCTAssertEqual(active.visualState, .active)
        _ = active.body

        let hot = DailyWinRateCardView(snapshot: DailyWinRateSnapshot(dateKey: "2026-12-27", runsPlayed: 3, runsWon: 3, currentWinStreak: 3, bestWinStreak: 3))
        XCTAssertEqual(hot.visualState, .hotStreak)
        XCTAssertTrue(hot.accessibilitySummary.contains("100 percent"))
        _ = hot.body

        let banner = DailyWinRateErrorBannerView(error: .corruptedData, onReset: {})
        _ = banner.body
    }
    #endif
}
