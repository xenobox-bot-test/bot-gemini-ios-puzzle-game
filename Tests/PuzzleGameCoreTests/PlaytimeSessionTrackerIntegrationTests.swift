import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PlaytimeSessionTrackerIntegrationTests: XCTestCase {
    func testViewModelTracksSessionsReportsInvalidDurationAndResets() {
        let day1 = Date(timeIntervalSince1970: 1_700_000_000)
        let gameStore = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 701))
        let playtimeStore = InMemoryPlaytimeSessionStore()
        let playtimeController = PlaytimeSessionController(
            store: playtimeStore,
            dailyLimitSeconds: 600,
            referenceDate: day1
        )

        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            playtimeSessionController: playtimeController
        )

        viewModel.startPlaytimeSession(at: day1)
        let elapsed = viewModel.endPlaytimeSession(at: day1.addingTimeInterval(300))
        XCTAssertEqual(elapsed, 300)
        XCTAssertEqual(viewModel.playtimeSessionSnapshot?.todaySeconds, 300)
        XCTAssertNil(viewModel.lastPlaytimeSessionError)

        viewModel.startPlaytimeSession(at: day1)
        XCTAssertNil(viewModel.endPlaytimeSession(at: day1))
        XCTAssertEqual(viewModel.lastPlaytimeSessionError, .invalidDuration)

        let rootView = PuzzleGameScreen(viewModel: viewModel).makeRootView()
        XCTAssertTrue(rootView.shouldShowPlaytimeSummaryCard)
        XCTAssertTrue(rootView.shouldShowPlaytimeSessionError)

        viewModel.resetPlaytimeSession(referenceDate: day1)
        XCTAssertEqual(viewModel.playtimeSessionSnapshot?.todaySeconds, 0)
        XCTAssertNil(viewModel.lastPlaytimeSessionError)
    }

    func testFileBackedAssemblyPersistsPlaytimeAndRecoversFromCorruptedStore() {
        let suiteName = "PlaytimeSessionTrackerIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-playtime-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let key = "test.playtime_session.v1"
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 702),
            userDefaults: defaults,
            playtimeSessionKey: key
        )
        firstAssembly.startPlaytimeSession(at: start)
        XCTAssertEqual(firstAssembly.endPlaytimeSession(at: start.addingTimeInterval(180)), 180)

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 702),
            userDefaults: defaults,
            playtimeSessionKey: key
        )
        XCTAssertEqual(secondAssembly.playtimeSessionSnapshot?.todaySeconds, 180)

        secondAssembly.resetAllPlayerProgress()
        XCTAssertEqual(secondAssembly.playtimeSessionSnapshot?.todaySeconds, 0)

        defaults.set(Data("corrupted".utf8), forKey: key)
        let brokenAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 702),
            userDefaults: defaults,
            playtimeSessionKey: key
        )
        XCTAssertEqual(brokenAssembly.lastPlaytimeSessionError, .corruptedData)

        let brokenRootView = brokenAssembly.makeScreen().makeRootView()
        XCTAssertTrue(brokenRootView.shouldShowPlaytimeSessionError)

        brokenAssembly.resetPlaytimeSession()
        XCTAssertNil(brokenAssembly.lastPlaytimeSessionError)
    }
}
#endif
