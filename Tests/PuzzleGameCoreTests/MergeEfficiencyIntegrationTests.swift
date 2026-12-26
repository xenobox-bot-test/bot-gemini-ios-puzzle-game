import Foundation
import XCTest
@testable import PuzzleGameCore

final class MergeEfficiencyIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    private func makeTempDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-merge-eff-int-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: url)
        }
        return url
    }

    @available(macOS 11.0, iOS 14.0, *)
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.merge.eff.int.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testAssemblyPersistsMergeEfficiencyIntoRootView() throws {
        let tempDir = try makeTempDirectory()
        let defaults = makeIsolatedDefaults()

        let first = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 6201),
            userDefaults: defaults
        )
        XCTAssertTrue(first.recordMergeEfficiencyRun(moves: 40, scoreGained: 480))

        let second = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 6202),
            userDefaults: defaults
        )
        let rootView = second.makeScreen().makeRootView()
        XCTAssertEqual(rootView.mergeEfficiencySnapshot?.totalMoves, 40)
        XCTAssertEqual(rootView.mergeEfficiencySnapshot?.averageScorePerMove ?? 0, 12.0, accuracy: 0.001)
        XCTAssertEqual(rootView.activeStoreErrorCount, 0)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedMergeEfficiencySurfacesAndRecovers() throws {
        let tempDir = try makeTempDirectory()
        let defaults = makeIsolatedDefaults()
        defaults.set(Data("bad-json".utf8), forKey: "puzzle_game.merge_efficiency.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 6203),
            userDefaults: defaults
        )
        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.mergeEfficiencyError, .corruptedData)
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.storeErrorRecoverySeverity, .single)

        rootView.onResetMergeEfficiency?()
        let recovered = assembly.makeScreen().makeRootView()
        XCTAssertNil(recovered.mergeEfficiencyError)
        XCTAssertEqual(recovered.activeStoreErrorCount, 0)
        XCTAssertEqual(recovered.storeErrorRecoverySeverity, .none)
    }
    #endif
}
