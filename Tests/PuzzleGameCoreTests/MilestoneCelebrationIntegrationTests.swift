import Foundation
import XCTest
@testable import PuzzleGameCore

final class MilestoneCelebrationIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    private func makeTempDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-milestone-celebration-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: url)
        }
        return url
    }

    @available(macOS 11.0, iOS 14.0, *)
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.milestone.celebration.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMoveReachingMilestoneTriggersBannerOnceAndDismisses() throws {
        let gameStore = InMemoryGameStateStore()
        let board = GameBoard(
            cells: [
                [32, 32, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        try gameStore.save(GameSession(board: board, bestScore: 0))

        let assembly = PuzzleGameAppAssembly(
            gameStore: gameStore,
            generator: SeededGenerator(seed: 9401)
        )
        let viewModel = assembly.gameViewModel

        viewModel.send(.move(.left))
        viewModel.send(.finishAnimation)
        XCTAssertEqual(viewModel.milestoneCelebrationSnapshot?.activeMilestone, 64)
        XCTAssertEqual(viewModel.milestoneCelebrationSnapshot?.hasCelebrated(64), true)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.milestoneCelebrationSnapshot?.activeMilestone, 64)
        XCTAssertNotNil(rootView.onDismissMilestoneCelebration)
        _ = rootView.body

        rootView.onDismissMilestoneCelebration?()
        XCTAssertNil(viewModel.milestoneCelebrationSnapshot?.activeMilestone)
        XCTAssertEqual(viewModel.milestoneCelebrationSnapshot?.hasCelebrated(64), true)

        viewModel.send(.move(.right))
        viewModel.send(.finishAnimation)
        XCTAssertNil(viewModel.milestoneCelebrationSnapshot?.activeMilestone)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(viewModel.milestoneCelebrationSnapshot, MilestoneCelebrationSnapshot())
        XCTAssertNil(viewModel.lastMilestoneCelebrationError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMakeFileBackedSurfacesCorruptedCelebrationStoreAndClearsOnResetCallback() throws {
        let tempDir = try makeTempDirectory()
        let defaults = makeIsolatedDefaults()
        defaults.set(Data("corrupted-json".utf8), forKey: "puzzle_game.milestone_celebration.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 9402),
            userDefaults: defaults
        )
        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.milestoneCelebrationError, .corruptedData)
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertNotNil(rootView.onResetMilestoneCelebration)

        rootView.onResetMilestoneCelebration?()
        let recovered = assembly.makeScreen().makeRootView()
        XCTAssertNil(recovered.milestoneCelebrationError)
        XCTAssertEqual(recovered.activeStoreErrorCount, 0)
    }
    #endif
}
