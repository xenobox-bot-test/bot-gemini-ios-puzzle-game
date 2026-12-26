import XCTest
@testable import PuzzleGameCore

final class SessionGoalChecklistIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testGameplayMovesAutoCompleteChecklistAndResetAllClears() {
        let store = InMemorySessionGoalChecklistStore()
        let assembly = PuzzleGameAppAssembly(
            sessionGoalChecklistStore: store,
            generator: SeededGenerator(seed: 9501)
        )
        let viewModel = assembly.gameViewModel
        XCTAssertEqual(viewModel.sessionGoalChecklistSnapshot?.completedCount, 0)

        let directions: [MoveDirection] = [.left, .up, .right, .down, .left, .up, .right, .down]
        for direction in directions {
            viewModel.send(.move(direction))
            viewModel.send(.finishAnimation)
        }

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.sessionGoalChecklistSnapshot)
        XCTAssertNil(rootView.sessionGoalChecklistError)
        _ = rootView.body

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.sessionGoalChecklistSnapshot, SessionGoalChecklistSnapshot())
        XCTAssertNil(assembly.lastSessionGoalChecklistError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testDeterministicBoardAutoCompletesFirstMergeAndReachTile64AndRetainsOnUndo() throws {
        let gameStore = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [32, 32, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        try gameStore.save(GameSession(board: board, bestScore: 0))

        let store = InMemorySessionGoalChecklistStore()
        let assembly = PuzzleGameAppAssembly(
            gameStore: gameStore,
            sessionGoalChecklistStore: store,
            generator: SeededGenerator(seed: 9503)
        )
        let viewModel = assembly.gameViewModel
        XCTAssertEqual(viewModel.sessionGoalChecklistSnapshot, SessionGoalChecklistSnapshot())

        viewModel.send(.move(.left))
        viewModel.send(.finishAnimation)

        XCTAssertEqual(
            viewModel.sessionGoalChecklistSnapshot,
            SessionGoalChecklistSnapshot(completedItems: [.makeFirstMerge, .reachTile64])
        )
        XCTAssertFalse(viewModel.sessionGoalChecklistSnapshot?.isCompleted(.completeCleanStreak5) ?? true)

        viewModel.send(.undo)
        XCTAssertEqual(
            viewModel.sessionGoalChecklistSnapshot,
            SessionGoalChecklistSnapshot(completedItems: [.makeFirstMerge, .reachTile64])
        )

        viewModel.send(.startNewGame)
        XCTAssertEqual(viewModel.sessionGoalChecklistSnapshot, SessionGoalChecklistSnapshot())
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testDeterministicCleanStreak5AutoCompletesAfterFiveConsecutiveValidMoves() throws {
        let gameStore = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        try gameStore.save(GameSession(board: board, bestScore: 0))

        let store = InMemorySessionGoalChecklistStore()
        let assembly = PuzzleGameAppAssembly(
            gameStore: gameStore,
            sessionGoalChecklistStore: store,
            generator: SeededGenerator(seed: 9504)
        )
        let viewModel = assembly.gameViewModel

        let warmup: [MoveDirection] = [.down, .up, .down]
        for direction in warmup {
            viewModel.send(.move(direction))
            viewModel.send(.finishAnimation)
        }
        XCTAssertFalse(viewModel.sessionGoalChecklistSnapshot?.isCompleted(.completeCleanStreak5) ?? true)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.undoStreakSnapshot?.currentNoUndoMoves, 0)

        let streakMoves: [MoveDirection] = [.down, .up, .down, .up]
        for direction in streakMoves {
            viewModel.send(.move(direction))
            viewModel.send(.finishAnimation)
        }
        XCTAssertEqual(viewModel.undoStreakSnapshot?.currentNoUndoMoves, 4)
        XCTAssertFalse(viewModel.sessionGoalChecklistSnapshot?.isCompleted(.completeCleanStreak5) ?? true)

        viewModel.send(.move(.down))
        viewModel.send(.finishAnimation)
        XCTAssertEqual(viewModel.undoStreakSnapshot?.currentNoUndoMoves, 5)
        XCTAssertTrue(viewModel.sessionGoalChecklistSnapshot?.isCompleted(.completeCleanStreak5) ?? false)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStoreSurfacesErrorAndPreservesItAcrossStartNewGame() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("SessionGoalChecklistIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "SessionGoalChecklistIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(Data("corrupt-json".utf8), forKey: "puzzle_game.session_goal_checklist.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 9502),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastSessionGoalChecklistError, .corruptedData)

        let viewModel = assembly.gameViewModel
        viewModel.send(.startNewGame)
        XCTAssertEqual(assembly.lastSessionGoalChecklistError, .corruptedData)

        for direction in [MoveDirection.left, .right, .up, .down, .left, .up] {
            viewModel.send(.move(direction))
            viewModel.send(.finishAnimation)
        }
        XCTAssertEqual(assembly.lastSessionGoalChecklistError, .corruptedData)
        XCTAssertEqual(assembly.sessionGoalChecklistSnapshot, SessionGoalChecklistSnapshot())
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.session_goal_checklist.v1"), Data("corrupt-json".utf8))

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.sessionGoalChecklistError, .corruptedData)
        _ = rootView.body

        rootView.onResetSessionGoalChecklist?()
        XCTAssertNil(assembly.lastSessionGoalChecklistError)
        XCTAssertEqual(assembly.sessionGoalChecklistSnapshot, SessionGoalChecklistSnapshot())
    }
    #endif

    func testRootViewAppliesDimmingOnlyToChecklistCardAndNotErrorBanner() throws {
        let rootViewURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Sources/PuzzleGameCore/PuzzleRootView.swift")
        let source = try String(contentsOf: rootViewURL, encoding: .utf8)

        let expectedCardBlock = [
            "            if let sessionGoalChecklistSnapshot {",
            "                SessionGoalChecklistCardView(snapshot: sessionGoalChecklistSnapshot)",
            "                    .opacity(secondaryChromeOpacity)",
            "            }"
        ].joined(separator: "\n")
        XCTAssertTrue(source.contains(expectedCardBlock))

        let expectedErrorBlock = [
            "            if let sessionGoalChecklistError {",
            "                SessionGoalChecklistErrorBannerView(",
            "                    error: sessionGoalChecklistError,",
            "                    onReset: onResetSessionGoalChecklist",
            "                )",
            "            }"
        ].joined(separator: "\n")
        XCTAssertTrue(source.contains(expectedErrorBlock))
    }
}
