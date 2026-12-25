import Foundation
#if canImport(SwiftUI)
import SwiftUI
#endif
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

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBannerViewExposesSemanticSystemImageForEachKind() {
        let saveError = GameStatusBanner(kind: .saveError, message: "Could not save your progress.")
        XCTAssertEqual(
            GameStatusBannerView(banner: saveError, onDismiss: {}).systemImageName,
            "exclamationmark.triangle.fill"
        )

        let restore = GameStatusBanner(kind: .restoreFallback, message: "Started a new game.")
        XCTAssertEqual(
            GameStatusBannerView(banner: restore, onDismiss: {}).systemImageName,
            "arrow.counterclockwise.circle.fill"
        )

        let daily = GameStatusBanner(kind: .dailyChallenge(dateIdentifier: "2026-12-25"), message: "Daily Challenge 2026-12-25")
        XCTAssertEqual(
            GameStatusBannerView(banner: daily, onDismiss: {}).systemImageName,
            "calendar.badge.clock"
        )
    }
    #endif

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBannerViewTitleTextAndBorderColorMatchKind() {
        let saveError = GameStatusBannerView(
            banner: GameStatusBanner(kind: .saveError, message: "Disk full"),
            onDismiss: {}
        )
        let restore = GameStatusBannerView(
            banner: GameStatusBanner(kind: .restoreFallback, message: "Started fresh"),
            onDismiss: {}
        )
        let daily = GameStatusBannerView(
            banner: GameStatusBanner(kind: .dailyChallenge(dateIdentifier: "2026-12-25"), message: "New seed ready"),
            onDismiss: {}
        )

        XCTAssertEqual(saveError.titleText, "Save Error")
        XCTAssertEqual(saveError.borderColor, Color.red.opacity(0.35))
        XCTAssertEqual(restore.titleText, "Restore Notice")
        XCTAssertEqual(restore.borderColor, Color.orange.opacity(0.35))
        XCTAssertEqual(daily.titleText, "Daily Challenge")
        XCTAssertEqual(daily.borderColor, Color.blue.opacity(0.35))
        _ = saveError.body
        _ = restore.body
        _ = daily.body
    }
    #endif

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBannerViewTrimsMessageAndHidesBlankBody() {
        let blank = GameStatusBannerView(
            banner: GameStatusBanner(kind: .saveError, message: "   \n\t  "),
            onDismiss: {}
        )
        let padded = GameStatusBannerView(
            banner: GameStatusBanner(kind: .restoreFallback, message: "  Recovered previous board  "),
            onDismiss: {}
        )

        XCTAssertFalse(blank.hasMessage)
        XCTAssertEqual(blank.trimmedMessage, "")
        XCTAssertTrue(padded.hasMessage)
        XCTAssertEqual(padded.trimmedMessage, "Recovered previous board")
        _ = blank.body
        _ = padded.body
    }
    #endif
}
