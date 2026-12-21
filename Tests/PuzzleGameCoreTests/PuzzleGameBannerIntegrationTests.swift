import Foundation
import XCTest
@testable import PuzzleGameCore

private final class ToggleFailingGameStateStore: GameStateStore {
    var shouldFailSave: Bool
    var storedData: Data?
    var restoreError: GamePersistenceError?
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(shouldFailSave: Bool = false, restoreError: GamePersistenceError? = nil) {
        self.shouldFailSave = shouldFailSave
        self.restoreError = restoreError
    }

    func save(_ session: GameSession) throws {
        if shouldFailSave {
            throw NSError(domain: "ToggleFailingGameStateStore", code: 1)
        }
        let payload = PersistedGameState(session: session)
        try payload.validate()
        storedData = try encoder.encode(payload)
    }

    func load() throws -> GameSession? {
        if let restoreError {
            throw restoreError
        }
        guard let storedData else {
            return nil
        }
        let payload = try decoder.decode(PersistedGameState.self, from: storedData)
        return try payload.makeSession()
    }

    func clear() throws {
        storedData = nil
    }
}

final class PuzzleGameBannerIntegrationTests: XCTestCase {
    func testDispatcherDismissesAndRearmsDailyChallengeBanner() {
        let store = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 1001))
        let dispatcher = PuzzleGameActionDispatcher(coordinator: coordinator)

        XCTAssertNil(dispatcher.activeBanner)

        let firstDate = Date(timeIntervalSince1970: 1_797_811_200)
        _ = dispatcher.dispatch(.startDailyChallenge(date: firstDate, size: .fourByFour))
        let expectedFirstId = DailyChallengeSeed(date: firstDate).dateIdentifier
        XCTAssertEqual(dispatcher.activeBanner?.kind, .dailyChallenge(dateIdentifier: expectedFirstId))

        _ = dispatcher.dispatch(.dismissBanner(.dailyChallenge))
        XCTAssertNil(dispatcher.activeBanner)

        let secondDate = Date(timeIntervalSince1970: 1_797_897_600)
        _ = dispatcher.dispatch(.startDailyChallenge(date: secondDate, size: .fourByFour))
        let expectedSecondId = DailyChallengeSeed(date: secondDate).dateIdentifier
        XCTAssertEqual(dispatcher.activeBanner?.kind, .dailyChallenge(dateIdentifier: expectedSecondId))

        _ = dispatcher.dispatch(.startNewGame)
        XCTAssertNil(dispatcher.activeBanner)
    }

    func testDispatcherSurfacesSaveErrorAboveRestoreFallbackAndRearmsAfterRecovery() {
        let store = ToggleFailingGameStateStore(shouldFailSave: false, restoreError: .corruptedData)
        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 1002))
        let dispatcher = PuzzleGameActionDispatcher(coordinator: coordinator)

        XCTAssertEqual(dispatcher.activeBanner?.kind, .restoreFallback)

        store.shouldFailSave = true
        _ = dispatcher.dispatch(.startNewGame)
        XCTAssertEqual(dispatcher.activeBanner?.kind, .saveError)

        _ = dispatcher.dispatch(.dismissBanner(.saveError))
        XCTAssertEqual(dispatcher.activeBanner?.kind, .restoreFallback)

        _ = dispatcher.dispatch(.dismissBanner(.restoreFallback))
        XCTAssertNil(dispatcher.activeBanner)

        store.shouldFailSave = false
        _ = dispatcher.dispatch(.selectBoardSize(.fiveByFive))
        XCTAssertNil(coordinator.lastSaveError)

        store.shouldFailSave = true
        _ = dispatcher.dispatch(.selectBoardSize(.fourByFour))
        XCTAssertEqual(dispatcher.activeBanner?.kind, .saveError)
    }

    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testViewModelPublishesActiveBannerAndDismissesIt() {
        let store = ToggleFailingGameStateStore(shouldFailSave: false, restoreError: nil)
        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 1003))
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        var bannerKinds: [GameStatusBannerKind?] = []
        let cancellable = viewModel.$activeBanner.sink { banner in
            bannerKinds.append(banner?.kind)
        }
        defer { cancellable.cancel() }

        let date = Date(timeIntervalSince1970: 1_797_811_200)
        viewModel.send(.startDailyChallenge(date: date, size: .fourByFour))
        let expectedId = DailyChallengeSeed(date: date).dateIdentifier
        XCTAssertEqual(viewModel.activeBanner?.kind, .dailyChallenge(dateIdentifier: expectedId))

        viewModel.dismissActiveBanner()
        XCTAssertNil(viewModel.activeBanner)
        XCTAssertTrue(bannerKinds.contains(.dailyChallenge(dateIdentifier: expectedId)))
        XCTAssertEqual(bannerKinds.last ?? nil, nil)
    }
    #endif
}
