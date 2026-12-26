import Foundation
import XCTest
@testable import PuzzleGameCore

final class EndlessScoreGoalIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    private func makeTempDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-endless-goal-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: url)
        }
        return url
    }

    @available(macOS 11.0, iOS 14.0, *)
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.endless.goal.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testAssemblyViewModelAndRootViewWireEndlessScoreGoalLifecycle() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 301))
        XCTAssertTrue(assembly.selectEndlessScoreGoalTarget(.tenThousand))
        XCTAssertTrue(assembly.recordEndlessScoreGoal(12_000))
        XCTAssertEqual(assembly.endlessScoreGoalSnapshot?.isReached, true)
        XCTAssertEqual(assembly.endlessScoreGoalSnapshot?.goalsReachedCount, 1)
        XCTAssertNil(assembly.lastEndlessScoreGoalError)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 0)
        XCTAssertNotNil(rootView.onSelectEndlessScoreGoalTarget)

        rootView.onSelectEndlessScoreGoalTarget?(.fiftyThousand)
        XCTAssertEqual(assembly.endlessScoreGoalSnapshot?.target, .fiftyThousand)
        XCTAssertEqual(assembly.endlessScoreGoalSnapshot?.isReached, false)

        XCTAssertFalse(assembly.recordEndlessScoreGoal(-1))
        XCTAssertEqual(assembly.lastEndlessScoreGoalError, .invalidScore)
        let errorRootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(errorRootView.activeStoreErrorCount, 1)
        XCTAssertEqual(errorRootView.endlessScoreGoalError, .invalidScore)

        assembly.resetAllPlayerProgress()
        let resetRootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(resetRootView.activeStoreErrorCount, 0)
        XCTAssertEqual(resetRootView.endlessScoreGoalSnapshot, EndlessScoreGoalSnapshot())
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMakeFileBackedSurfacesCorruptedEndlessScoreGoalAndClearsOnResetCallback() throws {
        let tempDir = try makeTempDirectory()
        let defaults = makeIsolatedDefaults()
        defaults.set(Data("corrupted-json".utf8), forKey: "puzzle_game.endless_score_goal.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 302),
            userDefaults: defaults
        )
        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.endlessScoreGoalError, .corruptedData)
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertNotNil(rootView.onResetEndlessScoreGoal)

        rootView.onResetEndlessScoreGoal?()
        let recovered = assembly.makeScreen().makeRootView()
        XCTAssertNil(recovered.endlessScoreGoalError)
        XCTAssertEqual(recovered.activeStoreErrorCount, 0)
    }
    #endif
}
