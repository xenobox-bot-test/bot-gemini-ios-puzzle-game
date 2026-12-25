import XCTest
@testable import PuzzleGameCore

final class PuzzleGameScreenResultAndEndlessTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testScreenMakeRootViewWiresDailyDateShareAndEndlessCallbacks() {
        let store = InMemoryGameStateStore()
        let wonBoard = GameBoard(cells: [
            [2048, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 2048)
        try? store.save(GameSession(board: wonBoard, bestScore: 2048))

        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 51))
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        var capturedShareText: String?
        let screen = PuzzleGameScreen(viewModel: viewModel, onShareResult: { text in
            capturedShareText = text
        })

        let rootView = screen.makeRootView()
        XCTAssertTrue(rootView.shouldShowResultSummaryCard)
        XCTAssertTrue(rootView.canContinueEndless)
        XCTAssertNil(rootView.dailyDateIdentifier)

        rootView.triggerShareResult()
        XCTAssertNotNil(capturedShareText)
        XCTAssertEqual(viewModel.lastSharedResultText, capturedShareText)
        XCTAssertTrue(capturedShareText?.contains("Result: Victory") == true)

        rootView.triggerContinueEndless()
        XCTAssertTrue(viewModel.isEndlessMode)
        XCTAssertTrue(viewModel.isBoardPlaying)
        XCTAssertFalse(viewModel.canContinueEndless)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testScreenMakeRootViewPropagatesActiveDailyDateIdentifier() {
        let store = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 52))
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let dailyDate = Date(timeIntervalSince1970: 1_700_000_000)
        viewModel.startDailyChallenge(date: dailyDate, size: .fourByFour)

        let screen = PuzzleGameScreen(viewModel: viewModel)
        let rootView = screen.makeRootView()

        XCTAssertEqual(rootView.dailyDateIdentifier, viewModel.activeDailyDateIdentifier)
        XCTAssertNotNil(rootView.dailyDateIdentifier)
        XCTAssertTrue(rootView.resultSummary.shareText.contains("Puzzle Game Daily (\(rootView.dailyDateIdentifier!))"))
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testLastSharedResultTextClearsOnNewGameDailyAndBoardSizeChange() {
        let wonBoard = GameBoard(cells: [
            [2048, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 2048)

        let startNewStore = InMemoryGameStateStore()
        try? startNewStore.save(GameSession(board: wonBoard, bestScore: 2048))
        let startNewVM = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(store: startNewStore, generator: SeededGenerator(seed: 61))
        )
        startNewVM.shareCurrentResult()
        XCTAssertNotNil(startNewVM.lastSharedResultText)
        startNewVM.send(.startNewGame)
        XCTAssertNil(startNewVM.lastSharedResultText)

        let dailyStore = InMemoryGameStateStore()
        try? dailyStore.save(GameSession(board: wonBoard, bestScore: 2048))
        let dailyVM = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(store: dailyStore, generator: SeededGenerator(seed: 62))
        )
        dailyVM.shareCurrentResult()
        XCTAssertNotNil(dailyVM.lastSharedResultText)
        dailyVM.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: .fourByFour)
        XCTAssertNil(dailyVM.lastSharedResultText)

        let sizeStore = InMemoryGameStateStore()
        try? sizeStore.save(GameSession(board: wonBoard, bestScore: 2048))
        let sizeVM = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(store: sizeStore, generator: SeededGenerator(seed: 63))
        )
        sizeVM.shareCurrentResult()
        XCTAssertNotNil(sizeVM.lastSharedResultText)
        sizeVM.send(.selectBoardSize(.fiveByFive))
        XCTAssertNil(sizeVM.lastSharedResultText)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testLastSharedResultTextClearsOnContinueEndlessAndPreservesOnBannerDismiss() {
        let store = InMemoryGameStateStore()
        let wonBoard = GameBoard(cells: [
            [2048, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 2048)
        try? store.save(GameSession(board: wonBoard, bestScore: 2048))

        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 64))
        )
        let screen = PuzzleGameScreen(viewModel: viewModel)
        let rootView = screen.makeRootView()

        rootView.triggerShareResult()
        XCTAssertNotNil(viewModel.lastSharedResultText)

        viewModel.send(.dismissBanner(.dailyChallenge))
        XCTAssertNotNil(viewModel.lastSharedResultText)

        rootView.triggerContinueEndless()
        XCTAssertTrue(viewModel.isEndlessMode)
        XCTAssertTrue(viewModel.isBoardPlaying)
        XCTAssertNil(viewModel.lastSharedResultText)
    }
    #endif
}
