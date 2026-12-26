import XCTest
@testable import PuzzleGameCore

final class ScoreTargetAlertIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testDeterministicMergeTriggersAlertDismissAndStartNewGameResetsSession() throws {
        let gameStore = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [512, 512, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        try gameStore.save(GameSession(board: board, bestScore: 0))

        let alertStore = InMemoryScoreTargetAlertStore(
            initialSnapshot: ScoreTargetAlertSnapshot(targetScore: 1000)
        )
        let assembly = PuzzleGameAppAssembly(
            gameStore: gameStore,
            scoreTargetAlertStore: alertStore,
            generator: SeededGenerator(seed: 9601)
        )
        let viewModel = assembly.gameViewModel
        XCTAssertEqual(viewModel.scoreTargetAlertSnapshot?.targetScore, 1000)
        XCTAssertFalse(viewModel.scoreTargetAlertSnapshot?.isAlertVisible ?? true)

        viewModel.send(.move(.left))
        viewModel.send(.finishAnimation)

        XCTAssertTrue(viewModel.scoreTargetAlertSnapshot?.hasReachedTarget ?? false)
        XCTAssertEqual(viewModel.scoreTargetAlertSnapshot?.reachedScore, 1024)
        XCTAssertTrue(viewModel.scoreTargetAlertSnapshot?.isAlertVisible ?? false)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.scoreTargetAlertSnapshot)
        XCTAssertNil(rootView.scoreTargetAlertError)
        _ = rootView.body

        rootView.onDismissScoreTargetAlert?()
        XCTAssertFalse(assembly.scoreTargetAlertSnapshot?.isAlertVisible ?? true)
        XCTAssertTrue(assembly.scoreTargetAlertSnapshot?.hasReachedTarget ?? false)

        viewModel.send(.startNewGame)
        XCTAssertEqual(assembly.scoreTargetAlertSnapshot?.targetScore, 1000)
        XCTAssertFalse(assembly.scoreTargetAlertSnapshot?.hasReachedTarget ?? true)
        XCTAssertFalse(assembly.scoreTargetAlertSnapshot?.isAlertVisible ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.scoreTargetAlertSnapshot, ScoreTargetAlertSnapshot())
        XCTAssertNil(assembly.lastScoreTargetAlertError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAcrossMovesAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ScoreTargetAlertIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "ScoreTargetAlertIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-score-target".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.score_target_alert.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 9602),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastScoreTargetAlertError, .corruptedData)

        let viewModel = assembly.gameViewModel
        viewModel.send(.startNewGame)
        for direction in [MoveDirection.left, .right, .up, .down] {
            viewModel.send(.move(direction))
            viewModel.send(.finishAnimation)
        }
        XCTAssertEqual(assembly.lastScoreTargetAlertError, .corruptedData)
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.score_target_alert.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.scoreTargetAlertError, .corruptedData)
        _ = rootView.body

        rootView.onResetScoreTargetAlert?()
        XCTAssertNil(assembly.lastScoreTargetAlertError)
        XCTAssertEqual(assembly.scoreTargetAlertSnapshot, ScoreTargetAlertSnapshot())
    }
    #endif

    func testRootViewAppliesDimmingOnlyToCardAndNotErrorBanner() throws {
        let rootViewURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Sources/PuzzleGameCore/PuzzleRootView.swift")
        let source = try String(contentsOf: rootViewURL, encoding: .utf8)

        let expectedCardBlock = [
            "            if let scoreTargetAlertSnapshot {",
            "                ScoreTargetAlertCardView(",
            "                    snapshot: scoreTargetAlertSnapshot,",
            "                    currentScore: state.currentScore,",
            "                    onDismiss: onDismissScoreTargetAlert",
            "                )",
            "                .opacity(secondaryChromeOpacity)",
            "            }"
        ].joined(separator: "\n")
        XCTAssertTrue(source.contains(expectedCardBlock))

        let expectedErrorBlock = [
            "            if let scoreTargetAlertError {",
            "                ScoreTargetAlertErrorBannerView(",
            "                    error: scoreTargetAlertError,",
            "                    onReset: onResetScoreTargetAlert",
            "                )",
            "            }"
        ].joined(separator: "\n")
        XCTAssertTrue(source.contains(expectedErrorBlock))
    }
}
