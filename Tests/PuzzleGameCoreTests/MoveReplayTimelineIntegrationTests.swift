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
}
#endif
