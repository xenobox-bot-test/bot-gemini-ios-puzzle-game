import XCTest
@testable import PuzzleGameCore

final class MergeChainGoalIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testMergeChainGoalHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            mergeChainGoalStore: InMemoryMergeChainGoalStore(),
            generator: SeededGenerator(seed: 10031)
        )
        XCTAssertEqual(assembly.mergeChainGoalSnapshot, MergeChainGoalSnapshot())

        XCTAssertTrue(assembly.recordMergeChain(3))
        XCTAssertEqual(assembly.mergeChainGoalSnapshot?.bestChainInSession, 3)
        XCTAssertEqual(assembly.mergeChainGoalSnapshot?.goalsCompletedCount, 1)

        XCTAssertTrue(assembly.resetMergeChainSessionProgress())
        XCTAssertEqual(assembly.mergeChainGoalSnapshot?.bestChainInSession, 0)
        XCTAssertEqual(assembly.mergeChainGoalSnapshot?.goalsCompletedCount, 1)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.mergeChainGoalSnapshot)
        XCTAssertNil(rootView.mergeChainGoalError)
        _ = rootView.body

        rootView.onSelectMergeChainGoalTarget?(5)
        XCTAssertEqual(assembly.mergeChainGoalSnapshot?.targetChainLength, 5)

        rootView.onToggleMergeChainGoalEnabled?()
        XCTAssertFalse(assembly.mergeChainGoalSnapshot?.isEnabled ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.mergeChainGoalSnapshot, MergeChainGoalSnapshot())
        XCTAssertNil(assembly.lastMergeChainGoalError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("MergeChainGoalIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "MergeChainGoalIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-merge-chain-goal".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.merge_chain_goal.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10032),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastMergeChainGoalError, .corruptedData)

        XCTAssertFalse(assembly.setMergeChainGoalEnabled(false))
        XCTAssertFalse(assembly.setMergeChainGoalTarget(6))
        XCTAssertFalse(assembly.recordMergeChain(4))
        XCTAssertFalse(assembly.resetMergeChainSessionProgress())
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.merge_chain_goal.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.mergeChainGoalError, .corruptedData)
        _ = rootView.body

        rootView.onResetMergeChainGoal?()
        XCTAssertNil(assembly.lastMergeChainGoalError)
        XCTAssertEqual(assembly.mergeChainGoalSnapshot, MergeChainGoalSnapshot())
    }
    #endif
}
