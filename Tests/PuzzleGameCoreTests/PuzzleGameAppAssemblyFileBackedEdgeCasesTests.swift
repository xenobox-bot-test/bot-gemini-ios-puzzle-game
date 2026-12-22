import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameAppAssemblyFileBackedEdgeCasesTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    private func makeBaseDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-app-assembly-edge-\(UUID().uuidString)", isDirectory: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: url)
        }
        return url
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMakeFileBackedCreatesMissingNestedDirectoryOnSave() throws {
        let baseDir = try makeBaseDirectory()
        let nestedDir = baseDir.appendingPathComponent("nested/state", isDirectory: true)
        let referenceDate = Date(timeIntervalSince1970: 1_797_897_600)
        let seed = DailyChallengeSeed(date: referenceDate)

        XCTAssertFalse(FileManager.default.fileExists(atPath: nestedDir.path))

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: nestedDir,
            generator: SeededGenerator(seed: 3001)
        )
        assembly.gameViewModel.send(.startNewGame)
        assembly.settingsViewModel.send(.selectTheme(.dark))
        assembly.dailyStatsController.recordCompletion(for: seed, score: 1024, highestTile: 256)

        let fm = FileManager.default
        XCTAssertTrue(fm.fileExists(atPath: nestedDir.appendingPathComponent("game-state.json").path))
        XCTAssertTrue(fm.fileExists(atPath: nestedDir.appendingPathComponent("settings.json").path))
        XCTAssertTrue(fm.fileExists(atPath: nestedDir.appendingPathComponent("daily-stats.json").path))
        XCTAssertNil(assembly.gameViewModel.lastSaveError)
        XCTAssertNil(assembly.settingsViewModel.lastSaveError)
        XCTAssertNil(assembly.dailyStatsController.lastSaveError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMakeFileBackedFallsBackSafelyOnCorruptedFilesAndRecovers() throws {
        let dir = try makeBaseDirectory()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let corruptedData = Data("{not-valid-json".utf8)
        try corruptedData.write(to: dir.appendingPathComponent("game-state.json"))
        try corruptedData.write(to: dir.appendingPathComponent("settings.json"))
        try corruptedData.write(to: dir.appendingPathComponent("daily-stats.json"))

        let referenceDate = Date(timeIntervalSince1970: 1_797_897_600)
        let seed = DailyChallengeSeed(date: referenceDate)

        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: dir,
            generator: SeededGenerator(seed: 3002)
        )
        let firstScreen = firstAssembly.makeScreen(dailyReferenceDate: referenceDate)

        XCTAssertNotNil(firstAssembly.gameViewModel.lastRestoreError)
        XCTAssertNotNil(firstAssembly.settingsViewModel.lastRestoreError)
        XCTAssertNotNil(firstAssembly.dailyStatsController.lastRestoreError)
        XCTAssertEqual(firstScreen.activePalette, .forTheme(.classic))
        XCTAssertEqual(firstAssembly.gameViewModel.rootState.board.size, 4)
        XCTAssertEqual(firstAssembly.dailyStatsController.stats.completedDates.count, 0)

        firstAssembly.gameViewModel.send(.startNewGame)
        firstAssembly.settingsViewModel.send(.selectTheme(.highContrast))
        firstAssembly.dailyStatsController.recordCompletion(for: seed, score: 2048, highestTile: 512)

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: dir,
            generator: SeededGenerator(seed: 3003)
        )
        secondAssembly.gameViewModel.refreshDailyBadgeSummary(asOf: seed)
        let secondScreen = secondAssembly.makeScreen(dailyReferenceDate: referenceDate)

        XCTAssertNil(secondAssembly.gameViewModel.lastRestoreError)
        XCTAssertNil(secondAssembly.settingsViewModel.lastRestoreError)
        XCTAssertNil(secondAssembly.dailyStatsController.lastRestoreError)
        XCTAssertEqual(secondScreen.activePalette, .forTheme(.highContrast))
        XCTAssertEqual(secondScreen.resolvedDailyBadgeSummary?.activeStreak, 1)
        XCTAssertEqual(secondScreen.resolvedDailyBadgeSummary?.isCompletedToday, true)
    }
    #endif
}
