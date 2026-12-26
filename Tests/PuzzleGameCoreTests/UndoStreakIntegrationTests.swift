import Foundation
import XCTest
@testable import PuzzleGameCore

final class UndoStreakIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    private func makeTempDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-undo-streak-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: url)
        }
        return url
    }

    @available(macOS 11.0, iOS 14.0, *)
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.undo.streak.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMoveAndUndoEventsAutomaticallyUpdateUndoStreakAndResetClears() throws {
        let gameStore = InMemoryGameStateStore()
        let initialBoard = GameBoard(
            cells: [
                [0, 2, 0, 2],
                [0, 0, 4, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        try gameStore.save(GameSession(board: initialBoard, bestScore: 0))

        let assembly = PuzzleGameAppAssembly(
            gameStore: gameStore,
            generator: SeededGenerator(seed: 9301)
        )
        let viewModel = assembly.gameViewModel

        viewModel.send(.move(.left))
        viewModel.send(.finishAnimation)
        viewModel.send(.move(.right))
        viewModel.send(.finishAnimation)
        XCTAssertEqual(viewModel.undoStreakSnapshot?.currentNoUndoMoves, 2)
        XCTAssertEqual(viewModel.undoStreakSnapshot?.bestNoUndoMoves, 2)
        XCTAssertEqual(viewModel.undoStreakSnapshot?.totalUndosUsed, 0)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.undoStreakSnapshot?.currentNoUndoMoves, 0)
        XCTAssertEqual(viewModel.undoStreakSnapshot?.bestNoUndoMoves, 2)
        XCTAssertEqual(viewModel.undoStreakSnapshot?.totalUndosUsed, 1)

        XCTAssertTrue(assembly.selectFocusModePreset(.zen))
        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.secondaryChromeOpacity, 0.8, accuracy: 0.001)
        XCTAssertEqual(rootView.undoStreakSnapshot?.bestNoUndoMoves, 2)
        _ = rootView.body

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(viewModel.undoStreakSnapshot, UndoStreakSnapshot())
        XCTAssertNil(viewModel.lastUndoStreakError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMakeFileBackedSurfacesCorruptedUndoStreakAndClearsOnResetCallback() throws {
        let tempDir = try makeTempDirectory()
        let defaults = makeIsolatedDefaults()
        defaults.set(Data("corrupted-json".utf8), forKey: "puzzle_game.undo_streak.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 9302),
            userDefaults: defaults
        )
        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.undoStreakError, .corruptedData)
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertNotNil(rootView.onResetUndoStreak)

        rootView.onResetUndoStreak?()
        let recovered = assembly.makeScreen().makeRootView()
        XCTAssertNil(recovered.undoStreakError)
        XCTAssertEqual(recovered.activeStoreErrorCount, 0)
    }
    #endif
}
