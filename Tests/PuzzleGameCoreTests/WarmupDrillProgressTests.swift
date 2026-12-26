import Foundation
import XCTest
@testable import PuzzleGameCore

final class WarmupDrillProgressTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.warmup.drill.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testCompleteStepsAcrossDaysAndPersist() {
        let defaults = makeIsolatedDefaults()
        let key = "test.warmup.v1"
        let store = UserDefaultsWarmupDrillStore(userDefaults: defaults, key: key)
        let controller = WarmupDrillController(store: store)

        XCTAssertTrue(controller.completeStep(.mergeCombo, dateIdentifier: "2026-12-26"))
        XCTAssertFalse(controller.snapshot.isDailyComplete)
        XCTAssertEqual(controller.snapshot.totalWarmupsCompleted, 0)

        XCTAssertTrue(controller.completeStep(.cleanCorner, dateIdentifier: "2026-12-26"))
        XCTAssertTrue(controller.completeStep(.scoreSprint, dateIdentifier: "2026-12-26"))
        XCTAssertTrue(controller.snapshot.isDailyComplete)
        XCTAssertEqual(controller.snapshot.totalWarmupsCompleted, 1)

        XCTAssertTrue(controller.completeStep(.scoreSprint, dateIdentifier: "2026-12-26"))
        XCTAssertEqual(controller.snapshot.totalWarmupsCompleted, 1)

        let reloaded = WarmupDrillController(store: store)
        XCTAssertTrue(reloaded.completeStep(.mergeCombo, dateIdentifier: "2026-12-27"))
        XCTAssertEqual(reloaded.snapshot.completedSteps, [.mergeCombo])
        XCTAssertEqual(reloaded.snapshot.totalWarmupsCompleted, 1)

        reloaded.reset()
        XCTAssertTrue(reloaded.snapshot.completedSteps.isEmpty)
        XCTAssertEqual(reloaded.snapshot.totalWarmupsCompleted, 0)
    }

    func testEmptyDateAndCorruptedDataErrors() {
        let defaults = makeIsolatedDefaults()
        let key = "test.warmup.corrupt.v1"
        defaults.set(Data("broken".utf8), forKey: key)

        let store = UserDefaultsWarmupDrillStore(userDefaults: defaults, key: key)
        let controller = WarmupDrillController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)

        XCTAssertFalse(controller.completeStep(.mergeCombo, dateIdentifier: "   "))
        XCTAssertEqual(controller.lastError, .emptyDateIdentifier)

        controller.reset()
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardVisualStatesAndAccessibilityStrings() {
        let notStarted = WarmupDrillCardView(snapshot: WarmupDrillSnapshot())
        XCTAssertEqual(notStarted.visualState, .notStarted)
        XCTAssertEqual(notStarted.accessibilitySummary, "Daily warmup not started")

        let inProgress = WarmupDrillCardView(
            snapshot: WarmupDrillSnapshot(completedSteps: [.mergeCombo], activeDateIdentifier: "2026-12-26")
        )
        XCTAssertEqual(inProgress.visualState, .inProgress)
        XCTAssertEqual(inProgress.accessibilitySummary, "Daily warmup in progress, 1 of 3 complete")

        let completed = WarmupDrillCardView(
            snapshot: WarmupDrillSnapshot(
                completedSteps: Set(WarmupDrillStep.allCases),
                activeDateIdentifier: "2026-12-26",
                totalWarmupsCompleted: 2
            )
        )
        XCTAssertEqual(completed.visualState, .completed)
        XCTAssertEqual(completed.accessibilitySummary, "Daily warmup completed, total warmups 2")
    }
    #endif
}
