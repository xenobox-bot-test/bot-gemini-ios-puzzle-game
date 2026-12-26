import Foundation
import XCTest
@testable import PuzzleGameCore

final class FocusModeAndWarmupIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    private func makeTempDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-focus-warmup-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: url)
        }
        return url
    }

    @available(macOS 11.0, iOS 14.0, *)
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.focus.warmup.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testRootViewFocusModeFlagsReflectActivePresetWhilePlaying() {
        let board = GameBoard(size: 4)
        let state = PuzzleRootState.from(session: GameSession(board: board))

        let noneView = PuzzleRootView(state: state, onUndo: {}, onReset: {}, onSelectSize: { _ in })
        XCTAssertFalse(noneView.shouldHideScoreInFocusMode)
        XCTAssertFalse(noneView.shouldHideTimerInFocusMode)
        XCTAssertFalse(noneView.shouldDimChromeInFocusMode)

        let standardView = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            focusModeSnapshot: .forPreset(.standard)
        )
        XCTAssertFalse(standardView.shouldHideScoreInFocusMode)
        XCTAssertFalse(standardView.shouldHideTimerInFocusMode)
        XCTAssertFalse(standardView.shouldDimChromeInFocusMode)

        let zenView = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            focusModeSnapshot: .forPreset(.zen)
        )
        XCTAssertTrue(zenView.shouldHideScoreInFocusMode)
        XCTAssertTrue(zenView.shouldHideTimerInFocusMode)
        XCTAssertTrue(zenView.shouldDimChromeInFocusMode)

        let competitionView = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            focusModeSnapshot: .forPreset(.competition)
        )
        XCTAssertFalse(competitionView.shouldHideScoreInFocusMode)
        XCTAssertFalse(competitionView.shouldHideTimerInFocusMode)
        XCTAssertTrue(competitionView.shouldDimChromeInFocusMode)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMovesAdvanceWarmupDrillAndResetClearsProgress() throws {
        let tempDir = try makeTempDirectory()
        let defaults = makeIsolatedDefaults()

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 8101),
            userDefaults: defaults
        )
        let viewModel = assembly.gameViewModel

        XCTAssertEqual(viewModel.warmupDrillSnapshot?.completedSteps.count, 0)

        let directions: [MoveDirection] = [.left, .down, .right, .up]
        for index in 0..<24 {
            if viewModel.warmupDrillSnapshot?.completedSteps.isEmpty == false &&
                viewModel.rootState.currentScore >= 8 {
                break
            }
            viewModel.send(.move(directions[index % directions.count]))
        }

        XCTAssertFalse(viewModel.warmupDrillSnapshot?.completedSteps.isEmpty ?? true)
        XCTAssertNotNil(viewModel.warmupDrillSnapshot?.activeDateIdentifier)
        XCTAssertFalse(viewModel.warmupDrillSnapshot?.activeDateIdentifier.isEmpty ?? true)

        XCTAssertTrue(assembly.recordPersonalBestRun(boardSize: 4, score: 1200, highestTile: 128))
        XCTAssertEqual(assembly.makeScreen().makeRootView().personalBestArchiveSnapshot?.overallBestScore, 1200)

        assembly.resetAllPlayerProgress()
        XCTAssertTrue(viewModel.warmupDrillSnapshot?.completedSteps.isEmpty ?? false)
        XCTAssertEqual(assembly.personalBestArchiveSnapshot?.overallBestScore, 0)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testHeaderViewMasksScoreAndProgressWhenFocusModeHidesScore() {
        let visibleHeader = PuzzleHeaderView(
            currentScore: 1200,
            bestScore: 2400,
            canUndo: true,
            selectedSize: .fourByFour,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertFalse(visibleHeader.isScoreHidden)
        XCTAssertTrue(visibleHeader.shouldShowBestProgress)
        XCTAssertEqual(visibleHeader.headerAccessibilitySummary, "Score: 1200, Best: 2400, Board size: 4x4")

        let hiddenHeader = PuzzleHeaderView(
            currentScore: 1200,
            bestScore: 2400,
            canUndo: true,
            selectedSize: .fourByFour,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            isScoreHidden: true
        )
        XCTAssertTrue(hiddenHeader.isScoreHidden)
        XCTAssertFalse(hiddenHeader.shouldShowBestProgress)
        XCTAssertEqual(hiddenHeader.headerAccessibilitySummary, "Score hidden in focus mode, Board size: 4x4")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testSecondaryChromeOpacityAndStaticUTCDayFormatter() {
        let board = GameBoard(size: 4)
        let state = PuzzleRootState.from(session: GameSession(board: board))

        let standardView = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            focusModeSnapshot: .forPreset(.standard)
        )
        XCTAssertEqual(standardView.secondaryChromeOpacity, 1.0, accuracy: 0.001)

        let zenView = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            focusModeSnapshot: .forPreset(.zen)
        )
        XCTAssertEqual(zenView.secondaryChromeOpacity, 0.8, accuracy: 0.001)

        let competitionView = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            focusModeSnapshot: .forPreset(.competition)
        )
        XCTAssertEqual(competitionView.secondaryChromeOpacity, 0.8, accuracy: 0.001)

        let date = Date(timeIntervalSince1970: 1_798_243_200)
        XCTAssertEqual(PuzzleGameViewModel.utcDayFormatter.string(from: date), "2026-12-26")
    }
    #endif
}
