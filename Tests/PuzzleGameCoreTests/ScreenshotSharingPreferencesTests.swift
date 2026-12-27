import XCTest
@testable import PuzzleGameCore

final class ScreenshotSharingPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsAndNoOpSaveGuard() {
        let store = InMemoryScreenshotSharingPreferencesStore()
        let controller = ScreenshotSharingPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.aspectRatio, .square)
        XCTAssertEqual(controller.snapshot.backgroundTheme, .matchBoard)
        XCTAssertEqual(controller.snapshot.watermarkPosition, .bottomRight)
        XCTAssertTrue(controller.snapshot.includePlayerNickname)
        XCTAssertTrue(controller.snapshot.includeMoveCount)
        XCTAssertFalse(controller.snapshot.includeDateStamp)
        XCTAssertEqual(controller.snapshot.hideLowScoreThreshold, 0)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setAspectRatio(.square))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setAspectRatio(.portraitStory))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setAspectRatio(.portraitStory))
        XCTAssertEqual(store.saveCallCount, 1)
    }

    func testResolvedPixelDimensionsAndScoreBadgeThreshold() {
        let square = ScreenshotSharingPreferencesSnapshot(aspectRatio: .square, hideLowScoreThreshold: 0)
        let sqDims = square.resolvedPixelDimensions(baseWidth: 1080)
        XCTAssertEqual(sqDims.width, 1080)
        XCTAssertEqual(sqDims.height, 1080)
        XCTAssertTrue(square.shouldIncludeScoreBadge(score: 0))
        XCTAssertFalse(square.shouldIncludeScoreBadge(score: -10))

        let story = ScreenshotSharingPreferencesSnapshot(aspectRatio: .portraitStory, hideLowScoreThreshold: 1000)
        let storyDims = story.resolvedPixelDimensions(baseWidth: 1080)
        XCTAssertEqual(storyDims.width, 1080)
        XCTAssertEqual(storyDims.height, 1920)
        XCTAssertFalse(story.shouldIncludeScoreBadge(score: 999))
        XCTAssertTrue(story.shouldIncludeScoreBadge(score: 1000))

        let card = ScreenshotSharingPreferencesSnapshot(aspectRatio: .landscapeCard)
        let cardDims = card.resolvedPixelDimensions(baseWidth: 1600)
        XCTAssertEqual(cardDims.width, 1600)
        XCTAssertEqual(cardDims.height, 900)
        XCTAssertTrue(ScreenshotWatermarkPosition.bottomRight.isVisible)
        XCTAssertFalse(ScreenshotWatermarkPosition.hidden.isVisible)
    }

    @MainActor
    func testThresholdValidationAndPersistenceFailure() {
        let store = InMemoryScreenshotSharingPreferencesStore()
        let controller = ScreenshotSharingPreferencesController(store: store)

        XCTAssertFalse(controller.setHideLowScoreThreshold(-50))
        XCTAssertEqual(controller.error, .invalidScoreThreshold(-50))
        XCTAssertEqual(controller.snapshot.hideLowScoreThreshold, 0)

        XCTAssertTrue(controller.setHideLowScoreThreshold(500))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.hideLowScoreThreshold, 500)

        store.saveError = .persistenceFailure("disk error")
        XCTAssertFalse(controller.setBackgroundTheme(.darkCarbon))
        XCTAssertEqual(controller.snapshot.backgroundTheme, .matchBoard)
        XCTAssertEqual(controller.error, .persistenceFailure("disk error"))
    }

    @MainActor
    func testUserDefaultsRoundTripAndNegativeDecodeRejection() {
        let suiteName = "ScreenshotSharingPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.screenshot_sharing_preferences"
        let store = UserDefaultsScreenshotSharingPreferencesStore(userDefaults: defaults, key: key)
        let controller = ScreenshotSharingPreferencesController(store: store)

        XCTAssertTrue(controller.setAspectRatio(.landscapeCard))
        XCTAssertTrue(controller.setBackgroundTheme(.brandAccent))
        XCTAssertTrue(controller.setWatermarkPosition(.topRight))
        XCTAssertTrue(controller.setIncludeDateStamp(true))
        XCTAssertTrue(controller.setHideLowScoreThreshold(250))

        let reloaded = ScreenshotSharingPreferencesController(store: store)
        XCTAssertEqual(reloaded.snapshot.aspectRatio, .landscapeCard)
        XCTAssertEqual(reloaded.snapshot.backgroundTheme, .brandAccent)
        XCTAssertEqual(reloaded.snapshot.watermarkPosition, .topRight)
        XCTAssertTrue(reloaded.snapshot.includeDateStamp)
        XCTAssertEqual(reloaded.snapshot.hideLowScoreThreshold, 250)

        let invalidPayload = #"{"aspectRatio":"square","backgroundTheme":"matchBoard","watermarkPosition":"hidden","includePlayerNickname":true,"includeMoveCount":true,"includeDateStamp":false,"hideLowScoreThreshold":-1}"#
        defaults.set(Data(invalidPayload.utf8), forKey: key)

        let corrupted = ScreenshotSharingPreferencesController(store: store)
        XCTAssertTrue(corrupted.isCorrupted)
        XCTAssertEqual(corrupted.error, .corruptedData)
        XCTAssertFalse(corrupted.setAspectRatio(.portraitStory))

        XCTAssertTrue(corrupted.reset())
        XCTAssertFalse(corrupted.isCorrupted)
        XCTAssertNil(corrupted.error)
        XCTAssertTrue(corrupted.setBackgroundTheme(.minimalLight))
        XCTAssertEqual(corrupted.snapshot.backgroundTheme, .minimalLight)
    }
}
