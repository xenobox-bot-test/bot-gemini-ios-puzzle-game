import Foundation
import XCTest
@testable import PuzzleGameCore

final class GameOverInsightSummaryTests: XCTestCase {
    func testEfficiencyDeltaAndHistoryCap() {
        let controller = GameOverInsightController(store: InMemoryGameOverInsightStore(), maxEntries: 2)
        controller.record(score: 500, highestTile: 64, totalMerges: 25)
        XCTAssertEqual(controller.snapshot.latest?.scoreDeltaFromPrevious, 500)
        XCTAssertEqual(controller.snapshot.latest?.averageScorePerMerge, 20.0)

        controller.record(score: 1200, highestTile: 128, totalMerges: 40)
        XCTAssertEqual(controller.snapshot.latest?.scoreDeltaFromPrevious, 700)
        XCTAssertEqual(controller.snapshot.latest?.improvementText, "+700 vs prev")
        XCTAssertEqual(controller.snapshot.latest?.goalProgress(targetTile: 2048), 128.0 / 2048.0)

        controller.record(score: 900, highestTile: 128, totalMerges: 30)
        XCTAssertEqual(controller.snapshot.entries.count, 2)
        XCTAssertEqual(controller.snapshot.latest?.scoreDeltaFromPrevious, -300)
        XCTAssertEqual(controller.snapshot.latest?.improvementText, "-300 vs prev")
    }

    func testUserDefaultsPersistenceAndCorruptionRecovery() {
        let suiteName = "GameOverInsightSummaryTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.game_over_insight.v1"
        let first = GameOverInsightController(
            store: UserDefaultsGameOverInsightStore(userDefaults: defaults, key: key)
        )
        first.record(score: 2048, highestTile: 512, totalMerges: 64)

        let second = GameOverInsightController(
            store: UserDefaultsGameOverInsightStore(userDefaults: defaults, key: key)
        )
        XCTAssertEqual(second.snapshot.latest?.score, 2048)

        defaults.set(Data("corrupted".utf8), forKey: key)
        let broken = GameOverInsightController(
            store: UserDefaultsGameOverInsightStore(userDefaults: defaults, key: key)
        )
        XCTAssertEqual(broken.lastError, .corruptedData)
        broken.reset()
        XCTAssertNil(broken.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewHeadlineText() {
        let empty = GameOverInsightSummaryCardView(snapshot: GameOverInsightSnapshot())
        XCTAssertEqual(empty.headlineText, "No game insights yet")
    }
    #endif
}
