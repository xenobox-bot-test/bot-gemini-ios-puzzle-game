import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class MoveReplayTimelineIntegrationTests: XCTestCase {
    func testFileBackedAssemblyPersistsPlaybackResetsAndRecovers() {
        let suiteName = "MoveReplayTimelineIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-replay-timeline-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let key = "test.move_replay_timeline.integration.v1"
        let first = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 904),
            userDefaults: defaults,
            moveReplayTimelineKey: key
        )
        first.appendReplayStep(direction: .left, scoreDelta: 4)
        first.appendReplayStep(direction: .up, scoreDelta: 8)
        first.stepReplayBackward()

        let second = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 904),
            userDefaults: defaults,
            moveReplayTimelineKey: key
        )
        XCTAssertEqual(second.moveReplayTimelineSnapshot?.steps.count, 2)
        XCTAssertEqual(second.moveReplayTimelineSnapshot?.currentIndex, 0)

        let rootView = second.makeScreen().makeRootView()
        XCTAssertTrue(rootView.shouldShowMoveReplayTimelineCard)

        second.resetAllPlayerProgress()
        XCTAssertEqual(second.moveReplayTimelineSnapshot?.steps.isEmpty, true)

        defaults.set(Data("corrupted".utf8), forKey: key)
        let broken = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 904),
            userDefaults: defaults,
            moveReplayTimelineKey: key
        )
        XCTAssertEqual(broken.lastMoveReplayTimelineError, .corruptedData)

        broken.resetMoveReplayTimeline()
        XCTAssertNil(broken.lastMoveReplayTimelineError)
    }

    func testAutoRecordsMoveAndSwipeAndResetsOnNewGame() {
        let store = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 908))
        let replayController = MoveReplayTimelineController(store: InMemoryMoveReplayTimelineStore())
        let sensitivityController = SwipeSensitivityController(store: InMemorySwipeSensitivityStore())
        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            moveReplayTimelineController: replayController,
            swipeSensitivityController: sensitivityController
        )

        XCTAssertEqual(viewModel.moveReplayTimelineSnapshot?.steps.count, 0)

        var madeMove = false
        for direction in MoveDirection.allCases {
            let before = viewModel.rootState.board
            viewModel.send(.move(direction))
            if viewModel.rootState.board != before {
                madeMove = true
                XCTAssertEqual(viewModel.moveReplayTimelineSnapshot?.steps.last?.direction, direction)
                break
            }
        }
        XCTAssertTrue(madeMove)
        let countAfterMove = viewModel.moveReplayTimelineSnapshot?.steps.count ?? 0
        XCTAssertGreaterThanOrEqual(countAfterMove, 1)

        viewModel.send(.startNewGame)
        XCTAssertEqual(viewModel.moveReplayTimelineSnapshot?.steps.count, 0)
    }

    func testReplayTimelineSyncsOnSuggestedMoveAndUndo() {
        let store = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 909))
        let replayController = MoveReplayTimelineController(store: InMemoryMoveReplayTimelineStore())
        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            moveReplayTimelineController: replayController
        )

        let before = viewModel.rootState.board
        let suggested = coordinator.suggestedMoveDirection
        viewModel.send(.applySuggestedMove)
        if viewModel.rootState.board != before, let suggested {
            XCTAssertEqual(viewModel.moveReplayTimelineSnapshot?.steps.count, 1)
            XCTAssertEqual(viewModel.moveReplayTimelineSnapshot?.steps.last?.direction, suggested)

            viewModel.send(.undo)
            XCTAssertEqual(viewModel.moveReplayTimelineSnapshot?.steps.count, 0)
        } else {
            XCTAssertEqual(viewModel.moveReplayTimelineSnapshot?.steps.count, 0)
        }
    }
}
#endif
