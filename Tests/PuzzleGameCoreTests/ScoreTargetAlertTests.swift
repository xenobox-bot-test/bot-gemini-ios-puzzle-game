import XCTest
@testable import PuzzleGameCore

final class ScoreTargetAlertTests: XCTestCase {
    func testEvaluateDismissAndResetForNewSession() {
        let controller = ScoreTargetAlertController(store: InMemoryScoreTargetAlertStore())
        XCTAssertEqual(controller.snapshot.targetScore, 1000)
        XCTAssertFalse(controller.snapshot.hasReachedTarget)
        XCTAssertFalse(controller.snapshot.isAlertVisible)
        XCTAssertEqual(controller.snapshot.progressFraction(for: -50), 0, accuracy: 0.001)
        XCTAssertEqual(controller.snapshot.progressFraction(for: 250), 0.25, accuracy: 0.001)
        XCTAssertEqual(controller.snapshot.progressFraction(for: 1500), 1.0, accuracy: 0.001)

        XCTAssertFalse(controller.evaluateScore(999))
        XCTAssertTrue(controller.evaluateScore(1024))
        XCTAssertTrue(controller.snapshot.hasReachedTarget)
        XCTAssertEqual(controller.snapshot.reachedScore, 1024)
        XCTAssertTrue(controller.snapshot.isAlertVisible)

        XCTAssertFalse(controller.evaluateScore(2048))
        XCTAssertEqual(controller.snapshot.reachedScore, 1024)

        XCTAssertTrue(controller.dismissAlert())
        XCTAssertFalse(controller.snapshot.isAlertVisible)
        XCTAssertTrue(controller.snapshot.hasReachedTarget)
        XCTAssertFalse(controller.dismissAlert())

        XCTAssertTrue(controller.setTargetScore(2000))
        XCTAssertEqual(controller.snapshot.targetScore, 2000)
        XCTAssertFalse(controller.snapshot.hasReachedTarget)

        XCTAssertTrue(controller.evaluateScore(2000))
        XCTAssertTrue(controller.resetForNewSession())
        XCTAssertEqual(controller.snapshot.targetScore, 2000)
        XCTAssertFalse(controller.snapshot.hasReachedTarget)
        XCTAssertFalse(controller.snapshot.isAlertVisible)
    }

    func testInvalidTargetScoreRejectedWithoutMutatingSnapshot() {
        let controller = ScoreTargetAlertController(store: InMemoryScoreTargetAlertStore())
        XCTAssertFalse(controller.setTargetScore(0))
        XCTAssertEqual(controller.lastError, .invalidTargetScore)
        XCTAssertEqual(controller.snapshot.targetScore, 1000)

        XCTAssertTrue(controller.setTargetScore(500))
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot.targetScore, 500)
    }

    func testUserDefaultsPersistenceAndCorruptedDataGuards() {
        let suiteName = "ScoreTargetAlertTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.score_target_alert"
        let store = UserDefaultsScoreTargetAlertStore(userDefaults: defaults, key: key)
        let first = ScoreTargetAlertController(store: store)
        XCTAssertTrue(first.setTargetScore(750))
        XCTAssertTrue(first.evaluateScore(800))

        let reloaded = ScoreTargetAlertController(store: store)
        XCTAssertEqual(reloaded.snapshot.targetScore, 750)
        XCTAssertEqual(reloaded.snapshot.reachedScore, 800)
        XCTAssertTrue(reloaded.snapshot.isAlertVisible)

        let badTarget = Data(#"{"targetScore":0,"reachedScore":null,"isAlertVisible":false}"#.utf8)
        defaults.set(badTarget, forKey: key)
        let corrupted = ScoreTargetAlertController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.setTargetScore(1200))
        XCTAssertFalse(corrupted.evaluateScore(1500))
        XCTAssertFalse(corrupted.dismissAlert())
        XCTAssertFalse(corrupted.resetForNewSession())
        XCTAssertEqual(defaults.data(forKey: key), badTarget)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, ScoreTargetAlertSnapshot())

        let impossibleReached = Data(#"{"targetScore":1000,"reachedScore":200,"isAlertVisible":true}"#.utf8)
        defaults.set(impossibleReached, forKey: key)
        let invalidReachedController = ScoreTargetAlertController(store: store)
        XCTAssertEqual(invalidReachedController.lastError, .corruptedData)
        XCTAssertEqual(invalidReachedController.snapshot, ScoreTargetAlertSnapshot())
        XCTAssertEqual(defaults.data(forKey: key), impossibleReached)

        let negativeReached = Data(#"{"targetScore":1000,"reachedScore":-50,"isAlertVisible":true}"#.utf8)
        defaults.set(negativeReached, forKey: key)
        let negativeController = ScoreTargetAlertController(store: store)
        XCTAssertEqual(negativeController.lastError, .corruptedData)
        XCTAssertEqual(negativeController.snapshot, ScoreTargetAlertSnapshot())
    }

    func testSaveFailurePreservesSnapshotAndNoOpPreservesLastError() {
        final class FailingScoreTargetAlertStore: ScoreTargetAlertStore {
            var stored = ScoreTargetAlertSnapshot()
            var saveError: Error?

            func load() throws -> ScoreTargetAlertSnapshot {
                stored
            }

            func save(_ snapshot: ScoreTargetAlertSnapshot) throws {
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = ScoreTargetAlertSnapshot()
                saveError = nil
            }
        }

        let store = FailingScoreTargetAlertStore()
        let controller = ScoreTargetAlertController(store: store)
        XCTAssertTrue(controller.setTargetScore(1500))
        let expectedSnapshot = controller.snapshot

        store.saveError = ScoreTargetAlertError.saveFailed
        XCTAssertFalse(controller.setTargetScore(2000))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, expectedSnapshot)

        XCTAssertFalse(controller.setTargetScore(1500))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, expectedSnapshot)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardAndErrorBannerVisualStatesAndAccessibilityStrings() {
        let tracking = ScoreTargetAlertCardView(
            snapshot: ScoreTargetAlertSnapshot(targetScore: 1000),
            currentScore: 400
        )
        XCTAssertEqual(tracking.visualState, .tracking)
        XCTAssertEqual(tracking.accessibilitySummary, "Score target 1000: 400 points so far")
        XCTAssertEqual(tracking.accessibilityHintText, "600 points remaining to reach your target.")
        _ = tracking.body

        let alertVisible = ScoreTargetAlertCardView(
            snapshot: ScoreTargetAlertSnapshot(targetScore: 1000, reachedScore: 1024, isAlertVisible: true),
            currentScore: 1024,
            onDismiss: {}
        )
        XCTAssertEqual(alertVisible.visualState, .alertVisible)
        XCTAssertEqual(alertVisible.accessibilitySummary, "Score target 1000 reached at 1024 points")
        XCTAssertEqual(alertVisible.accessibilityHintText, "Activate Dismiss to hide this target alert.")
        _ = alertVisible.body

        let dismissed = ScoreTargetAlertCardView(
            snapshot: ScoreTargetAlertSnapshot(targetScore: 1000, reachedScore: 1024, isAlertVisible: false),
            currentScore: 1200
        )
        XCTAssertEqual(dismissed.visualState, .reachedDismissed)
        XCTAssertEqual(dismissed.accessibilityHintText, "Target reached for this session.")
        _ = dismissed.body

        let banner = ScoreTargetAlertErrorBannerView(error: .corruptedData, onReset: {})
        _ = banner.body
    }
    #endif
}
