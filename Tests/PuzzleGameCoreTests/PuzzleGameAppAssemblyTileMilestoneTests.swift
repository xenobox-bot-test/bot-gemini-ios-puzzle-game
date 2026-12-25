import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyTileMilestoneTests: XCTestCase {
    func testFileBackedAssemblyPersistsTileMilestonesAcrossReload() throws {
        let suiteName = "PuzzleGameAppAssemblyTileMilestoneTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-assembly-milestone-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let milestonesKey = "test.tile_milestones.v1"
        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 31),
            userDefaults: defaults,
            tileMilestonesKey: milestonesKey
        )
        let board = GameBoard(cells: [
            [256, 128, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 1_200)
        _ = firstAssembly.tileMilestoneController.evaluate(board: board, boardSize: .fourByFour)

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 32),
            userDefaults: defaults,
            tileMilestonesKey: milestonesKey
        )
        XCTAssertEqual(secondAssembly.tileMilestoneSnapshot?.isReached(.tile256), true)
        XCTAssertEqual(secondAssembly.tileMilestoneSummaryText, "1/6 Tile Milestones Reached")
        XCTAssertNil(secondAssembly.lastTileMilestoneStoreError)

        secondAssembly.resetAllPlayerProgress()
        XCTAssertEqual(secondAssembly.tileMilestoneSnapshot?.reachedCount, 0)
        XCTAssertEqual(secondAssembly.tileMilestoneSummaryText, "0/6 Tile Milestones Reached")
    }

    func testCorruptedUserDefaultsSurfacesErrorBannerAndRecoversOnReset() {
        let suiteName = "PuzzleGameAppAssemblyTileMilestoneError.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-assembly-milestone-err-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let milestonesKey = "test.tile_milestones.corrupted"
        defaults.set(Data("{invalid".utf8), forKey: milestonesKey)

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 41),
            userDefaults: defaults,
            tileMilestonesKey: milestonesKey
        )
        XCTAssertEqual(assembly.lastTileMilestoneStoreError, .corruptedData)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertTrue(rootView.shouldShowMilestoneStoreError)

        var didReset = false
        let banner = TileMilestoneStoreErrorBannerView(error: .corruptedData) {
            didReset = true
        }
        XCTAssertEqual(banner.resetButtonTitle, "Reset")
        XCTAssertTrue(banner.accessibilityLabel.contains("could not be read"))
        banner.onReset?()
        XCTAssertTrue(didReset)

        rootView.onResetMilestones?()
        XCTAssertNil(assembly.lastTileMilestoneStoreError)
        XCTAssertEqual(assembly.tileMilestoneSnapshot?.reachedCount, 0)
    }

    func testUnsupportedSchemaVersionErrorMessage() {
        let error = TileMilestoneStoreError.unsupportedSchemaVersion(7)
        XCTAssertEqual(error.userFacingMessage, "Saved tile milestones use an unsupported format (v7).")
    }
}
#endif
