import Foundation
import XCTest
@testable import PuzzleGameCore

final class FocusModeAndPersonalBestIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    private func makeTempDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-focus-pb-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: url)
        }
        return url
    }

    @available(macOS 11.0, iOS 14.0, *)
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.focus.pb.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testAssemblyPersistsFocusModeAndPersonalBestIntoRootView() throws {
        let tempDir = try makeTempDirectory()
        let defaults = makeIsolatedDefaults()

        let first = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 5201),
            userDefaults: defaults
        )
        XCTAssertTrue(first.selectFocusModePreset(.zen))
        XCTAssertTrue(first.recordPersonalBestRun(boardSize: 4, score: 6100, highestTile: 512))

        let second = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 5202),
            userDefaults: defaults
        )
        let rootView = second.makeScreen().makeRootView()

        XCTAssertEqual(rootView.focusModeSnapshot?.preset, .zen)
        XCTAssertTrue(rootView.focusModeSnapshot?.hideScoreDuringRun ?? false)
        XCTAssertEqual(rootView.personalBestArchiveSnapshot?.overallBestScore, 6100)
        XCTAssertEqual(rootView.activeStoreErrorCount, 0)

        rootView.onSelectFocusModePreset?(.competition)
        let updated = second.makeScreen().makeRootView()
        XCTAssertEqual(updated.focusModeSnapshot?.preset, .competition)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFocusModeAndPersonalBestSurfaceAndRecover() throws {
        let tempDir = try makeTempDirectory()
        let defaults = makeIsolatedDefaults()
        let corrupt = Data("bad-json".utf8)
        defaults.set(corrupt, forKey: "puzzle_game.focus_mode.v1")
        defaults.set(corrupt, forKey: "puzzle_game.personal_best_archive.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 5203),
            userDefaults: defaults
        )
        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.focusModeError, .corruptedData)
        XCTAssertEqual(rootView.personalBestArchiveError, .corruptedData)
        XCTAssertEqual(rootView.activeStoreErrorCount, 2)
        XCTAssertEqual(rootView.storeErrorRecoverySeverity, .multiple)

        rootView.onResetFocusMode?()
        rootView.onResetPersonalBestArchive?()
        let recovered = assembly.makeScreen().makeRootView()
        XCTAssertNil(recovered.focusModeError)
        XCTAssertNil(recovered.personalBestArchiveError)
        XCTAssertEqual(recovered.activeStoreErrorCount, 0)
        XCTAssertEqual(recovered.storeErrorRecoverySeverity, .none)
    }
    #endif
}
