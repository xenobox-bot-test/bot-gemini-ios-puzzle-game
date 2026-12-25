import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class GameOverInsightSummaryIntegrationTests: XCTestCase {
    func testFileBackedAssemblyPersistsResetsAndRecoversInsights() {
        let suiteName = "GameOverInsightSummaryIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-insights-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let key = "test.game_over_insight.integration.v1"
        let first = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 905),
            userDefaults: defaults,
            gameOverInsightKey: key
        )
        first.recordGameOverInsight(score: 1024, highestTile: 128, totalMerges: 40)
        first.recordGameOverInsight(score: 1524, highestTile: 256, totalMerges: 50)

        let second = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 905),
            userDefaults: defaults,
            gameOverInsightKey: key
        )
        XCTAssertEqual(second.gameOverInsightSnapshot?.entries.count, 2)
        XCTAssertEqual(second.gameOverInsightSnapshot?.latest?.scoreDeltaFromPrevious, 500)

        let rootView = second.makeScreen().makeRootView()
        XCTAssertTrue(rootView.shouldShowGameOverInsightCard)

        second.resetAllPlayerProgress()
        XCTAssertEqual(second.gameOverInsightSnapshot?.isEmpty, true)

        defaults.set(Data("corrupted".utf8), forKey: key)
        let broken = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 905),
            userDefaults: defaults,
            gameOverInsightKey: key
        )
        XCTAssertEqual(broken.lastGameOverInsightError, .corruptedData)

        broken.resetGameOverInsights()
        XCTAssertNil(broken.lastGameOverInsightError)
    }
}
#endif
