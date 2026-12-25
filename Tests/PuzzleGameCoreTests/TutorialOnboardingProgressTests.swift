import Foundation
import XCTest
@testable import PuzzleGameCore

final class TutorialOnboardingProgressTests: XCTestCase {
    func testStepCompletionDuplicateGuardSkipAndRestart() {
        let controller = TutorialOnboardingController(store: InMemoryTutorialOnboardingStore())
        XCTAssertEqual(controller.snapshot.nextPendingStep, .swipeBasics)
        XCTAssertFalse(controller.snapshot.isCompleted)

        XCTAssertTrue(controller.completeStep(.swipeBasics))
        XCTAssertEqual(controller.snapshot.nextPendingStep, .mergeMatchingTiles)
        XCTAssertNil(controller.lastError)

        XCTAssertFalse(controller.completeStep(.swipeBasics))
        XCTAssertEqual(controller.lastError, .stepAlreadyCompleted(.swipeBasics))

        controller.skipTutorial()
        XCTAssertTrue(controller.snapshot.isCompleted)
        XCTAssertNil(controller.snapshot.nextPendingStep)

        XCTAssertFalse(controller.completeStep(.useUndoOnce))
        XCTAssertEqual(controller.lastError, .tutorialAlreadySkipped)

        controller.restart()
        XCTAssertFalse(controller.snapshot.isCompleted)
        XCTAssertEqual(controller.snapshot.nextPendingStep, .swipeBasics)
        XCTAssertNil(controller.lastError)
    }

    func testUserDefaultsPersistenceAndSchemaRecovery() throws {
        let suiteName = "TutorialOnboardingProgressTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.tutorial_onboarding.v1"
        let store = UserDefaultsTutorialOnboardingStore(userDefaults: defaults, key: key)
        let first = TutorialOnboardingController(store: store)
        XCTAssertTrue(first.completeStep(.swipeBasics))
        XCTAssertTrue(first.completeStep(.mergeMatchingTiles))

        let reloaded = TutorialOnboardingController(store: store)
        XCTAssertEqual(reloaded.snapshot.completedSteps.count, 2)
        XCTAssertEqual(reloaded.snapshot.nextPendingStep, .useUndoOnce)

        let unsupported = TutorialOnboardingSnapshot(schemaVersion: 8, completedSteps: [])
        defaults.set(try JSONEncoder().encode(unsupported), forKey: key)
        let unsupportedController = TutorialOnboardingController(store: store)
        XCTAssertEqual(unsupportedController.lastError, .unsupportedSchemaVersion(8))

        defaults.set(Data("broken".utf8), forKey: key)
        let brokenController = TutorialOnboardingController(store: store)
        XCTAssertEqual(brokenController.lastError, .corruptedData)

        brokenController.restart()
        XCTAssertNil(brokenController.lastError)
        XCTAssertEqual(brokenController.snapshot.completedSteps, [])
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testProgressCardText() {
        let active = TutorialProgressCardView(
            snapshot: TutorialOnboardingSnapshot(completedSteps: [.swipeBasics])
        )
        XCTAssertEqual(active.progressText, "1/4 done")

        let skipped = TutorialProgressCardView(
            snapshot: TutorialOnboardingSnapshot(completedSteps: [], isSkipped: true)
        )
        XCTAssertEqual(skipped.progressText, "Skipped")
    }
    #endif
}
