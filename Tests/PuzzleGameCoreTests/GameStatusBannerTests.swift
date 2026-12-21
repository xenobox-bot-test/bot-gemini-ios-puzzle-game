import Foundation
import XCTest
@testable import PuzzleGameCore

final class GameStatusBannerTests: XCTestCase {
    func testSaveErrorTakesHighestPriorityOverRestoreFallbackAndDailyChallenge() {
        let banner = GameStatusBanner.resolve(
            hasSaveError: true,
            restoreError: .corruptedData,
            activeDailyDateIdentifier: "2026-12-22"
        )

        XCTAssertEqual(banner?.kind, .saveError)
        XCTAssertEqual(banner?.message, "Could not save your progress.")
    }

    func testRestoreFallbackOverridesDailyChallengeWhenNoSaveError() {
        let banner = GameStatusBanner.resolve(
            hasSaveError: false,
            restoreError: .unsupportedSchemaVersion(99),
            activeDailyDateIdentifier: "2026-12-22"
        )

        XCTAssertEqual(banner?.kind, .restoreFallback)
        XCTAssertEqual(banner?.message, "Saved game version is unsupported. Started a new game.")
    }

    func testDismissingHigherPriorityBannersRevealsNextBannerThenNil() {
        let first = GameStatusBanner.resolve(
            hasSaveError: true,
            restoreError: .corruptedData,
            activeDailyDateIdentifier: "2026-12-22",
            dismissedKeys: []
        )
        XCTAssertEqual(first?.kind, .saveError)

        let second = GameStatusBanner.resolve(
            hasSaveError: true,
            restoreError: .corruptedData,
            activeDailyDateIdentifier: "2026-12-22",
            dismissedKeys: [.saveError]
        )
        XCTAssertEqual(second?.kind, .restoreFallback)

        let third = GameStatusBanner.resolve(
            hasSaveError: true,
            restoreError: .corruptedData,
            activeDailyDateIdentifier: "2026-12-22",
            dismissedKeys: [.saveError, .restoreFallback]
        )
        XCTAssertEqual(third?.kind, .dailyChallenge(dateIdentifier: "2026-12-22"))
        XCTAssertEqual(third?.message, "Daily Challenge 2026-12-22")

        let none = GameStatusBanner.resolve(
            hasSaveError: true,
            restoreError: .corruptedData,
            activeDailyDateIdentifier: "2026-12-22",
            dismissedKeys: [.saveError, .restoreFallback, .dailyChallenge]
        )
        XCTAssertNil(none)
    }

    func testBannerResolvesFromCoordinatorAcrossCorruptedRestoreAndDailyChallengeActions() {
        let store = InMemoryGameStateStore()
        store.storeRawData(Data("invalid-json".utf8))

        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 1201))
        let dispatcher = PuzzleGameActionDispatcher(coordinator: coordinator)

        let fallbackBanner = GameStatusBanner.resolve(from: coordinator)
        XCTAssertEqual(fallbackBanner?.kind, .restoreFallback)

        let date = Date(timeIntervalSince1970: 1_797_811_200)
        let expectedId = DailyChallengeSeed(date: date).dateIdentifier
        _ = dispatcher.dispatch(.startDailyChallenge(date: date, size: .fourByFour))
        _ = dispatcher.dispatch(.move(.left))
        _ = dispatcher.dispatch(.move(.up))
        _ = dispatcher.dispatch(.flushQueue)

        let dailyBanner = GameStatusBanner.resolve(from: coordinator, dismissedKeys: [.restoreFallback])
        XCTAssertEqual(dailyBanner?.kind, .dailyChallenge(dateIdentifier: expectedId))
    }
}
