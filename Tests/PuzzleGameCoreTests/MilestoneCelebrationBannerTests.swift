import XCTest
@testable import PuzzleGameCore

final class MilestoneCelebrationBannerTests: XCTestCase {
    func testTriggerIfNewPreventsDuplicatesAndDismissClearsActive() {
        let controller = MilestoneCelebrationController(store: InMemoryMilestoneCelebrationStore())
        XCTAssertFalse(controller.snapshot.isVisible)
        XCTAssertNil(controller.snapshot.activeMilestone)

        XCTAssertTrue(controller.triggerIfNew(milestone: 512))
        XCTAssertEqual(controller.snapshot.activeMilestone, 512)
        XCTAssertTrue(controller.snapshot.hasCelebrated(512))
        XCTAssertTrue(controller.snapshot.isVisible)

        XCTAssertFalse(controller.triggerIfNew(milestone: 512))
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.dismissActive())
        XCTAssertNil(controller.snapshot.activeMilestone)
        XCTAssertFalse(controller.snapshot.isVisible)
        XCTAssertTrue(controller.snapshot.hasCelebrated(512))
        XCTAssertFalse(controller.dismissActive())
    }

    func testInvalidMilestoneSetsErrorWithoutMutatingSnapshot() {
        let controller = MilestoneCelebrationController(store: InMemoryMilestoneCelebrationStore())
        XCTAssertFalse(controller.triggerIfNew(milestone: 1))
        XCTAssertEqual(controller.lastError, .invalidMilestone)
        XCTAssertEqual(controller.snapshot, MilestoneCelebrationSnapshot())
        XCTAssertEqual(
            MilestoneCelebrationError.invalidMilestone.userFacingMessage,
            "Milestone tile value must be at least 2."
        )
    }

    func testUserDefaultsPersistenceAndReset() {
        let suiteName = "MilestoneCelebrationBannerTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.milestone_celebration"
        let store = UserDefaultsMilestoneCelebrationStore(userDefaults: defaults, key: key)
        let first = MilestoneCelebrationController(store: store)
        XCTAssertTrue(first.triggerIfNew(milestone: 1024))
        XCTAssertTrue(first.dismissActive())

        let reloaded = MilestoneCelebrationController(store: store)
        XCTAssertTrue(reloaded.snapshot.hasCelebrated(1024))
        XCTAssertNil(reloaded.snapshot.activeMilestone)
        XCTAssertFalse(reloaded.triggerIfNew(milestone: 1024))

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, MilestoneCelebrationSnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testCorruptedUserDefaultsDataSetsCorruptedDataError() {
        let suiteName = "MilestoneCelebrationBannerTests.corrupt.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.milestone_celebration.corrupt"
        defaults.set(Data("not-json".utf8), forKey: key)

        let store = UserDefaultsMilestoneCelebrationStore(userDefaults: defaults, key: key)
        let controller = MilestoneCelebrationController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(controller.snapshot, MilestoneCelebrationSnapshot())

        controller.reset()
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBannerViewVisualStateAndAccessibilitySummary() {
        let hidden = MilestoneCelebrationBannerView(snapshot: MilestoneCelebrationSnapshot())
        XCTAssertEqual(hidden.visualState, .hidden)
        XCTAssertEqual(hidden.accessibilitySummary, "No active milestone celebration")

        let celebrating = MilestoneCelebrationBannerView(
            snapshot: MilestoneCelebrationSnapshot(shownMilestones: [2048], activeMilestone: 2048)
        )
        XCTAssertEqual(celebrating.visualState, .celebrating)
        XCTAssertEqual(celebrating.accessibilitySummary, "Milestone reached: tile 2048")
    }
    #endif
}
