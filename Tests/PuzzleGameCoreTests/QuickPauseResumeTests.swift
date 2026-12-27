import Foundation
import XCTest
@testable import PuzzleGameCore

final class QuickPauseResumeTests: XCTestCase {
    func testPauseResumeLifecycleAndGuards() {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let controller = QuickPauseResumeController(store: InMemoryQuickPauseResumeStore())

        XCTAssertNil(controller.resume(at: start))
        XCTAssertEqual(controller.lastError, .notPaused)

        XCTAssertTrue(controller.pause(reason: .userRequested, at: start))
        XCTAssertTrue(controller.snapshot.isPaused)
        XCTAssertEqual(controller.snapshot.reason, .userRequested)
        XCTAssertEqual(controller.snapshot.pauseCount, 1)
        XCTAssertNil(controller.lastError)

        XCTAssertFalse(controller.pause(reason: .appBackgrounded, at: start.addingTimeInterval(5)))
        XCTAssertEqual(controller.lastError, .alreadyPaused)

        let pausedSeconds = controller.resume(at: start.addingTimeInterval(45))
        XCTAssertEqual(pausedSeconds, 45)
        XCTAssertFalse(controller.snapshot.isPaused)
        XCTAssertEqual(controller.snapshot.totalPausedSeconds, 45)
        XCTAssertNil(controller.lastError)
    }

    func testUserDefaultsPersistenceAndSchemaRecovery() throws {
        let suiteName = "QuickPauseResumeTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.quick_pause.v1"
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let store = UserDefaultsQuickPauseResumeStore(userDefaults: defaults, key: key)
        let first = QuickPauseResumeController(store: store)
        XCTAssertTrue(first.pause(reason: .dailyLimitPrompt, at: start))

        let reloaded = QuickPauseResumeController(store: store)
        XCTAssertTrue(reloaded.snapshot.isPaused)
        XCTAssertEqual(reloaded.snapshot.reason, .dailyLimitPrompt)

        let unsupported = QuickPauseResumeSnapshot(schemaVersion: 5, isPaused: false)
        defaults.set(try JSONEncoder().encode(unsupported), forKey: key)
        let unsupportedController = QuickPauseResumeController(store: store)
        XCTAssertEqual(unsupportedController.lastError, .unsupportedSchemaVersion(5))

        defaults.set(Data("broken".utf8), forKey: key)
        let brokenController = QuickPauseResumeController(store: store)
        XCTAssertEqual(brokenController.lastError, .corruptedData)

        brokenController.reset()
        XCTAssertNil(brokenController.lastError)
        XCTAssertFalse(brokenController.snapshot.isPaused)
    }

    func testCorruptedDataGuardsAndSaveFailurePreservesSnapshot() {
        final class FailingQuickPauseResumeStore: QuickPauseResumeStore {
            var stored: QuickPauseResumeSnapshot?
            var loadError: Error?
            var saveError: Error?
            var saveCalls = 0

            func load() throws -> QuickPauseResumeSnapshot? {
                if let loadError {
                    throw loadError
                }
                return stored
            }

            func save(_ snapshot: QuickPauseResumeSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = nil
                loadError = nil
                saveError = nil
            }
        }

        let start = Date(timeIntervalSince1970: 1_700_000_000)

        let corruptedStore = FailingQuickPauseResumeStore()
        corruptedStore.loadError = QuickPauseResumeError.corruptedData
        let corruptedController = QuickPauseResumeController(store: corruptedStore)

        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        corruptedController.clearError()
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertFalse(corruptedController.pause(reason: .userRequested, at: start))
        XCTAssertNil(corruptedController.resume(at: start.addingTimeInterval(10)))
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertFalse(corruptedController.snapshot.isPaused)
        XCTAssertEqual(corruptedStore.saveCalls, 0)

        corruptedController.reset()
        XCTAssertNil(corruptedController.lastError)
        XCTAssertTrue(corruptedController.pause(reason: .userRequested, at: start))
        XCTAssertEqual(corruptedStore.saveCalls, 1)

        let saveFailStore = FailingQuickPauseResumeStore()
        let saveFailController = QuickPauseResumeController(store: saveFailStore)
        XCTAssertTrue(saveFailController.pause(reason: .userRequested, at: start))
        let pausedSnapshot = saveFailController.snapshot

        saveFailStore.saveError = NSError(domain: "QuickPauseResumeTests", code: 1)
        XCTAssertNil(saveFailController.resume(at: start.addingTimeInterval(30)))
        XCTAssertEqual(saveFailController.lastError, .corruptedData)
        XCTAssertEqual(saveFailController.snapshot, pausedSnapshot)

        saveFailController.reset()
        saveFailStore.saveError = NSError(domain: "QuickPauseResumeTests", code: 2)
        XCTAssertFalse(saveFailController.pause(reason: .appBackgrounded, at: start))
        XCTAssertEqual(saveFailController.lastError, .corruptedData)
        XCTAssertEqual(saveFailController.snapshot, QuickPauseResumeSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testOverlayHeadlineText() {
        let paused = QuickPauseOverlayCardView(
            snapshot: QuickPauseResumeSnapshot(isPaused: true, reason: .appBackgrounded, pauseCount: 1)
        )
        XCTAssertEqual(paused.headlineText, "Paused (Background)")

        let playing = QuickPauseOverlayCardView(snapshot: QuickPauseResumeSnapshot(isPaused: false))
        XCTAssertEqual(playing.headlineText, "Playing")
    }
    #endif
}
