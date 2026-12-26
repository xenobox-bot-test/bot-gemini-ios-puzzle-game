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
    func testCorruptedFileBackedStoreSurfacesErrorAndRecoversViaRootViewReset() throws {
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
