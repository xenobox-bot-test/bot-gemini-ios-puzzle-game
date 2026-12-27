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

    func testConsecutiveMilestonesQueueAndAdvanceOnDismiss() {
        let controller = MilestoneCelebrationController(store: InMemoryMilestoneCelebrationStore())

        XCTAssertTrue(controller.triggerIfNew(milestone: 64))
        XCTAssertTrue(controller.triggerIfNew(milestone: 128))
        XCTAssertTrue(controller.triggerIfNew(milestone: 256))
        XCTAssertFalse(controller.triggerIfNew(milestone: 128))

        XCTAssertEqual(controller.snapshot.activeMilestone, 64)
        XCTAssertEqual(controller.snapshot.pendingMilestones, [128, 256])
        XCTAssertEqual(controller.snapshot.pendingCount, 2)
        XCTAssertEqual(controller.snapshot.shownMilestones, [64, 128, 256])

        XCTAssertTrue(controller.dismissActive())
        XCTAssertEqual(controller.snapshot.activeMilestone, 128)
        XCTAssertEqual(controller.snapshot.pendingMilestones, [256])

        XCTAssertTrue(controller.dismissActive())
        XCTAssertEqual(controller.snapshot.activeMilestone, 256)
        XCTAssertEqual(controller.snapshot.pendingMilestones, [])

        XCTAssertTrue(controller.dismissActive())
        XCTAssertNil(controller.snapshot.activeMilestone)
        XCTAssertFalse(controller.snapshot.isVisible)
    }

    func testDecodesLegacySnapshotWithoutPendingMilestones() throws {
        let legacyJSON = Data(#"{"shownMilestones":[64,128],"activeMilestone":128}"#.utf8)
        let decoded = try JSONDecoder().decode(MilestoneCelebrationSnapshot.self, from: legacyJSON)

        XCTAssertEqual(decoded.shownMilestones, [64, 128])
        XCTAssertEqual(decoded.activeMilestone, 128)
        XCTAssertEqual(decoded.pendingMilestones, [])
        XCTAssertEqual(decoded.pendingCount, 0)
    }

    func testStrandedPendingMilestonesPromoteActiveAndFilterInvalidEntries() throws {
        let suiteName = "MilestoneCelebrationBannerTests.stranded.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.milestone_celebration.stranded"
        let json = Data(#"{"shownMilestones":[64,128,256],"activeMilestone":null,"pendingMilestones":[1,128,128,256]}"#.utf8)
        defaults.set(json, forKey: key)

        let store = UserDefaultsMilestoneCelebrationStore(userDefaults: defaults, key: key)
        let controller = MilestoneCelebrationController(store: store)

        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.snapshot.isVisible)
        XCTAssertEqual(controller.snapshot.activeMilestone, 128)
        XCTAssertEqual(controller.snapshot.pendingMilestones, [256])

        XCTAssertTrue(controller.dismissActive())
        XCTAssertEqual(controller.snapshot.activeMilestone, 256)
        XCTAssertEqual(controller.snapshot.pendingMilestones, [])

        XCTAssertTrue(controller.dismissActive())
        XCTAssertNil(controller.snapshot.activeMilestone)
        XCTAssertFalse(controller.snapshot.isVisible)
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
        XCTAssertTrue(first.triggerIfNew(milestone: 2048))

        let reloaded = MilestoneCelebrationController(store: store)
        XCTAssertEqual(reloaded.snapshot.activeMilestone, 1024)
        XCTAssertEqual(reloaded.snapshot.pendingMilestones, [2048])
        XCTAssertTrue(reloaded.dismissActive())
        XCTAssertEqual(reloaded.snapshot.activeMilestone, 2048)
        XCTAssertTrue(reloaded.dismissActive())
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

    func testCorruptedDataGuardsAndSaveFailurePreservesSnapshot() {
        final class FailingMilestoneCelebrationStore: MilestoneCelebrationStore {
            var stored = MilestoneCelebrationSnapshot()
            var loadError: Error?
            var saveError: Error?
            var saveCalls = 0

            func load() throws -> MilestoneCelebrationSnapshot {
                if let loadError {
                    throw loadError
                }
                return stored
            }

            func save(_ snapshot: MilestoneCelebrationSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = MilestoneCelebrationSnapshot()
                loadError = nil
                saveError = nil
            }
        }

        let corruptedStore = FailingMilestoneCelebrationStore()
        corruptedStore.loadError = MilestoneCelebrationError.corruptedData
        let corruptedController = MilestoneCelebrationController(store: corruptedStore)

        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertFalse(corruptedController.triggerIfNew(milestone: 512))
        XCTAssertFalse(corruptedController.dismissActive())
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertEqual(corruptedController.snapshot, MilestoneCelebrationSnapshot())
        XCTAssertEqual(corruptedStore.saveCalls, 0)

        corruptedController.reset()
        XCTAssertNil(corruptedController.lastError)
        XCTAssertTrue(corruptedController.triggerIfNew(milestone: 512))
        XCTAssertEqual(corruptedStore.saveCalls, 1)

        let saveFailStore = FailingMilestoneCelebrationStore()
        let saveFailController = MilestoneCelebrationController(store: saveFailStore)
        XCTAssertTrue(saveFailController.triggerIfNew(milestone: 256))
        let expectedSnapshot = saveFailController.snapshot

        saveFailStore.saveError = MilestoneCelebrationError.saveFailed
        XCTAssertFalse(saveFailController.triggerIfNew(milestone: 512))
        XCTAssertEqual(saveFailController.lastError, .saveFailed)
        XCTAssertEqual(saveFailController.snapshot, expectedSnapshot)

        XCTAssertFalse(saveFailController.triggerIfNew(milestone: 256))
        XCTAssertEqual(saveFailController.lastError, .saveFailed)

        saveFailStore.saveError = nil
        XCTAssertTrue(saveFailController.dismissActive())
        XCTAssertNil(saveFailController.lastError)
        XCTAssertFalse(saveFailController.dismissActive())
        saveFailStore.saveError = MilestoneCelebrationError.saveFailed
        XCTAssertFalse(saveFailController.triggerIfNew(milestone: 512))
        XCTAssertEqual(saveFailController.lastError, .saveFailed)
        XCTAssertFalse(saveFailController.dismissActive())
        XCTAssertEqual(saveFailController.lastError, .saveFailed)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBannerViewVisualStateAndAccessibilitySummary() {
        let hidden = MilestoneCelebrationBannerView(snapshot: MilestoneCelebrationSnapshot())
        XCTAssertEqual(hidden.visualState, .hidden)
        XCTAssertEqual(hidden.accessibilitySummary, "No active milestone celebration")
        XCTAssertEqual(hidden.accessibilityHintText, "Reach a new milestone tile to trigger a celebration.")

        let celebrating = MilestoneCelebrationBannerView(
            snapshot: MilestoneCelebrationSnapshot(shownMilestones: [2048], activeMilestone: 2048)
        )
        XCTAssertEqual(celebrating.visualState, .celebrating)
        XCTAssertEqual(celebrating.accessibilitySummary, "Milestone reached: tile 2048")
        XCTAssertEqual(celebrating.accessibilityHintText, "Activate Dismiss to close this celebration banner.")

        let queued = MilestoneCelebrationBannerView(
            snapshot: MilestoneCelebrationSnapshot(
                shownMilestones: [64, 128, 256],
                activeMilestone: 64,
                pendingMilestones: [128, 256]
            )
        )
        XCTAssertEqual(queued.accessibilitySummary, "Milestone reached: tile 64, 2 more waiting")
        XCTAssertEqual(
            queued.accessibilityHintText,
            "Activate Dismiss to show the next queued milestone celebration."
        )
    }
    #endif
}
