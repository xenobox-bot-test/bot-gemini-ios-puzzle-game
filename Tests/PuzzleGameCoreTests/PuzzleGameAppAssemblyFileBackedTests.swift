import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameAppAssemblyFileBackedTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    private func makeTempDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-app-assembly-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: url)
        }
        return url
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMakeFileBackedPersistsStateAcrossAssemblyInstances() throws {
        let tempDir = try makeTempDirectory()
        let referenceDate = Date(timeIntervalSince1970: 1_797_897_600)
        let seed = DailyChallengeSeed(date: referenceDate)

        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            defaultSize: .fiveByFive,
            generator: SeededGenerator(seed: 2901)
        )
        firstAssembly.settingsViewModel.send(.toggleSound)
        firstAssembly.settingsViewModel.send(.toggleReducedMotion)
        firstAssembly.settingsViewModel.send(.selectTheme(.dark))
        firstAssembly.dailyStatsController.recordCompletion(for: seed, score: 4096, highestTile: 1024)
        firstAssembly.gameViewModel.send(.startNewGame)
        let savedBoard = firstAssembly.gameViewModel.rootState.board

        var sounds: [PuzzleSoundEffect] = []
        var haptics: [PuzzleHapticStyle] = []
        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 2902),
            onSound: { sounds.append($0) },
            onHaptic: { haptics.append($0) }
        )
        let secondScreen = secondAssembly.makeScreen(dailyReferenceDate: referenceDate)
        secondAssembly.gameViewModel.refreshDailyBadgeSummary(asOf: seed)

        XCTAssertEqual(secondAssembly.gameViewModel.rootState.board, savedBoard)
        XCTAssertEqual(secondScreen.activePalette, .forTheme(.dark))
        XCTAssertEqual(secondAssembly.settingsViewModel.settings.soundEnabled, false)
        XCTAssertEqual(secondAssembly.settingsViewModel.settings.reducedMotion, true)
        XCTAssertEqual(secondScreen.resolvedDailyBadgeSummary?.activeStreak, 1)
        XCTAssertEqual(secondScreen.resolvedDailyBadgeSummary?.isCompletedToday, true)

        secondAssembly.gameViewModel.send(.startNewGame)
        XCTAssertTrue(sounds.isEmpty)
        XCTAssertEqual(haptics, [.light])
        XCTAssertEqual(secondAssembly.coordinator.lastFeedbackPlan?.animationDuration, 0.0)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMakeFileBackedPersistsResetsAcrossInstances() throws {
        let tempDir = try makeTempDirectory()
        let referenceDate = Date(timeIntervalSince1970: 1_797_897_600)
        let seed = DailyChallengeSeed(date: referenceDate)

        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 2903)
        )
        firstAssembly.settingsViewModel.send(.selectTheme(.highContrast))
        firstAssembly.dailyStatsController.recordCompletion(for: seed, score: 512, highestTile: 128)
        firstAssembly.settingsViewModel.send(.resetDefaults)
        firstAssembly.makeScreen(dailyReferenceDate: referenceDate).triggerResetDailyStats()

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 2904)
        )
        secondAssembly.gameViewModel.refreshDailyBadgeSummary(asOf: seed)
        let secondScreen = secondAssembly.makeScreen(dailyReferenceDate: referenceDate)

        XCTAssertEqual(secondScreen.activePalette, .forTheme(.classic))
        XCTAssertEqual(secondScreen.resolvedDailyBadgeSummary?.activeStreak, 0)
        XCTAssertEqual(secondScreen.resolvedDailyBadgeSummary?.isCompletedToday, false)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMakeFileBackedUsesCustomFileNames() throws {
        let tempDir = try makeTempDirectory()
        let referenceDate = Date(timeIntervalSince1970: 1_797_897_600)
        let seed = DailyChallengeSeed(date: referenceDate)

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 2905),
            gameStateFileName: "custom-game.json",
            settingsFileName: "custom-settings.json",
            dailyStatsFileName: "custom-daily.json"
        )
        assembly.gameViewModel.send(.startNewGame)
        assembly.settingsViewModel.send(.selectTheme(.dark))
        assembly.dailyStatsController.recordCompletion(for: seed, score: 256, highestTile: 64)

        let fm = FileManager.default
        XCTAssertTrue(fm.fileExists(atPath: tempDir.appendingPathComponent("custom-game.json").path))
        XCTAssertTrue(fm.fileExists(atPath: tempDir.appendingPathComponent("custom-settings.json").path))
        XCTAssertTrue(fm.fileExists(atPath: tempDir.appendingPathComponent("custom-daily.json").path))
    }
    #endif
}
