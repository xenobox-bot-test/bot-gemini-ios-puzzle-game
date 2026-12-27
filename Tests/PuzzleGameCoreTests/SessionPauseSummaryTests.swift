import Foundation
import XCTest
@testable import PuzzleGameCore

final class SessionPauseSummaryTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.session.pause.summary.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testPauseResumeAveragesAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.session_pause_summary.v1"
        let store = UserDefaultsSessionPauseSummaryStore(userDefaults: defaults, key: key)
        let controller = SessionPauseSummaryController(store: store)

        XCTAssertEqual(controller.snapshot.pauseCount, 0)
        XCTAssertFalse(controller.markResumed(elapsedSeconds: 10))

        XCTAssertTrue(controller.markPaused(score: 512, highestTile: 64))
        XCTAssertTrue(controller.snapshot.isCurrentlyPaused)
        XCTAssertEqual(controller.snapshot.pauseCount, 1)
        XCTAssertTrue(controller.markResumed(elapsedSeconds: 20))
        XCTAssertEqual(controller.snapshot.totalPausedSeconds, 20)
        XCTAssertEqual(controller.snapshot.longestPauseSeconds, 20)

        XCTAssertTrue(controller.markPaused(score: 1024, highestTile: 128))
        XCTAssertTrue(controller.markResumed(elapsedSeconds: 40))
        XCTAssertEqual(controller.snapshot.pauseCount, 2)
        XCTAssertEqual(controller.snapshot.averagePauseSeconds, 30)
        XCTAssertEqual(controller.snapshot.longestPauseSeconds, 40)

        let reloaded = SessionPauseSummaryController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, SessionPauseSummarySnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testCorruptedDataAndInvalidInputGuards() {
        let defaults = makeIsolatedDefaults()
        let key = "test.session_pause_summary.corrupt.v1"
        let invalidPayloads = [
            Data("invalid".utf8),
            Data(#"{"pauseCount":1,"totalPausedSeconds":10,"longestPauseSeconds":25,"lastPausedScore":0,"lastPausedHighestTile":0,"isCurrentlyPaused":false}"#.utf8)
        ]

        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let store = UserDefaultsSessionPauseSummaryStore(userDefaults: defaults, key: key)
            let controller = SessionPauseSummaryController(store: store)
            XCTAssertEqual(controller.lastError, .corruptedData)
            XCTAssertFalse(controller.markPaused(score: 100, highestTile: 32))
            XCTAssertFalse(controller.markResumed(elapsedSeconds: 10))
            XCTAssertEqual(controller.lastError, .corruptedData)
            XCTAssertEqual(defaults.data(forKey: key), payload)

            controller.reset()
            XCTAssertNil(controller.lastError)
            XCTAssertFalse(controller.markPaused(score: -1, highestTile: 32))
            XCTAssertEqual(controller.lastError, .invalidBoardState)
            XCTAssertFalse(controller.markResumed(elapsedSeconds: -5))
            XCTAssertEqual(controller.lastError, .invalidDuration)
        }
    }

    func testNoOpPauseAndResumeSkipSaveAndPreserveLastError() {
        final class CountingSessionPauseSummaryStore: SessionPauseSummaryStore {
            var stored = SessionPauseSummarySnapshot()
            var saveCalls = 0
            var saveError: Error?

            func load() throws -> SessionPauseSummarySnapshot {
                stored
            }

            func save(_ snapshot: SessionPauseSummarySnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = SessionPauseSummarySnapshot()
                saveError = nil
            }
        }

        let store = CountingSessionPauseSummaryStore()
        let controller = SessionPauseSummaryController(store: store)
        XCTAssertFalse(controller.markResumed(elapsedSeconds: 10))
        XCTAssertEqual(store.saveCalls, 0)

        XCTAssertTrue(controller.markPaused(score: 256, highestTile: 32))
        XCTAssertEqual(store.saveCalls, 1)

        store.saveError = SessionPauseSummaryError.saveFailed
        XCTAssertFalse(controller.markResumed(elapsedSeconds: 15))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, 2)

        store.saveError = nil
        XCTAssertFalse(controller.markPaused(score: 256, highestTile: 32))
        XCTAssertEqual(store.saveCalls, 2)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.markResumed(elapsedSeconds: 15))
        XCTAssertEqual(store.saveCalls, 3)
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardAndErrorBannerViews() {
        let idle = SessionPauseSummaryCardView(snapshot: SessionPauseSummarySnapshot())
        XCTAssertEqual(idle.visualState, .idle)
        XCTAssertEqual(idle.accessibilitySummary, "No session pauses recorded")
        _ = idle.body

        var resumed = false
        let paused = SessionPauseSummaryCardView(
            snapshot: SessionPauseSummarySnapshot(pauseCount: 1, lastPausedScore: 512, lastPausedHighestTile: 64, isCurrentlyPaused: true),
            onResume: { resumed = true }
        )
        XCTAssertEqual(paused.visualState, .paused)
        paused.onResume?()
        XCTAssertTrue(resumed)
        _ = paused.body

        let recorded = SessionPauseSummaryCardView(
            snapshot: SessionPauseSummarySnapshot(pauseCount: 2, totalPausedSeconds: 60, longestPauseSeconds: 40)
        )
        XCTAssertEqual(recorded.visualState, .recorded)
        XCTAssertTrue(recorded.accessibilitySummary.contains("longest 40 seconds"))
        _ = recorded.body

        let banner = SessionPauseSummaryErrorBannerView(error: .saveFailed, onReset: {})
        _ = banner.body
    }
    #endif
}
