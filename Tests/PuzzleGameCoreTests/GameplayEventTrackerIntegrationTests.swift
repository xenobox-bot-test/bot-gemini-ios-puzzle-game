import Foundation
import XCTest
@testable import PuzzleGameCore

final class GameplayEventTrackerIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    private func makeTempDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-gameplay-events-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: url)
        }
        return url
    }

    @available(macOS 11.0, iOS 14.0, *)
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.gameplay.events.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMoveActionsAutomaticallyUpdateTrackersAndUndoDoesNotInflate() throws {
        let tempDir = try makeTempDirectory()
        let defaults = makeIsolatedDefaults()

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 7101),
            userDefaults: defaults
        )
        let viewModel = assembly.gameViewModel

        XCTAssertEqual(viewModel.tileGoalTargetSnapshot?.bestReachedTile, 0)
        XCTAssertEqual(viewModel.cornerAnchorSnapshot?.totalChecks, 0)
        XCTAssertEqual(viewModel.mergeEfficiencySnapshot?.totalMoves, 0)
        XCTAssertEqual(viewModel.movePaceSnapshot?.totalMoves, 0)

        var movedCount = 0
        for direction in [MoveDirection.left, .down, .right, .up] {
            let before = viewModel.rootState.board
            viewModel.send(.move(direction))
            if viewModel.rootState.board != before {
                movedCount += 1
            }
            if movedCount >= 2 {
                break
            }
        }

        XCTAssertGreaterThanOrEqual(movedCount, 1)
        XCTAssertGreaterThan(viewModel.tileGoalTargetSnapshot?.bestReachedTile ?? 0, 0)
        XCTAssertEqual(viewModel.cornerAnchorSnapshot?.totalChecks, movedCount)
        XCTAssertEqual(viewModel.mergeEfficiencySnapshot?.totalMoves, movedCount)
        XCTAssertEqual(viewModel.movePaceSnapshot?.totalMoves, movedCount)
        XCTAssertGreaterThan(viewModel.movePaceSnapshot?.totalActiveSeconds ?? 0, 0)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.cornerAnchorSnapshot?.totalChecks, movedCount)
        XCTAssertEqual(viewModel.mergeEfficiencySnapshot?.totalMoves, movedCount)
        XCTAssertEqual(viewModel.movePaceSnapshot?.totalMoves, movedCount)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(viewModel.tileGoalTargetSnapshot?.bestReachedTile, 0)
        XCTAssertEqual(viewModel.cornerAnchorSnapshot?.totalChecks, 0)
        XCTAssertEqual(viewModel.mergeEfficiencySnapshot?.totalMoves, 0)
        XCTAssertEqual(viewModel.movePaceSnapshot?.totalMoves, 0)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testNoOpStartNewGameDoesNotRecordMoveMetrics() throws {
        let tempDir = try makeTempDirectory()
        let defaults = makeIsolatedDefaults()

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 7102),
            userDefaults: defaults
        )
        assembly.gameViewModel.send(.startNewGame)

        XCTAssertEqual(assembly.tileGoalTargetSnapshot?.bestReachedTile, 0)
        XCTAssertEqual(assembly.cornerAnchorSnapshot?.totalChecks, 0)
        XCTAssertEqual(assembly.mergeEfficiencySnapshot?.totalMoves, 0)
        XCTAssertEqual(assembly.movePaceSnapshot?.totalMoves, 0)
        XCTAssertEqual(assembly.personalBestArchiveSnapshot?.overallBestScore, 0)
    }
    #endif
}
