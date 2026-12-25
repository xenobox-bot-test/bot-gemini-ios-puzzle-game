import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class BoardSnapshotGalleryIntegrationTests: XCTestCase {
    func testFileBackedAssemblyPersistsResetsAndRecoversCorruptedStore() {
        let suiteName = "BoardSnapshotGalleryIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-snapshot-gallery-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let key = "test.board_snapshot_gallery.integration.v1"
        let first = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 901),
            userDefaults: defaults,
            boardSnapshotGalleryKey: key
        )
        first.recordBoardSnapshot(
            BoardSnapshotRecord(
                dateKey: "2026-12-26",
                boardSize: 4,
                score: 2048,
                highestTile: 256,
                moveCount: 120
            )
        )

        let second = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 901),
            userDefaults: defaults,
            boardSnapshotGalleryKey: key
        )
        XCTAssertEqual(second.boardSnapshotGallerySnapshot?.records.count, 1)
        XCTAssertEqual(second.boardSnapshotGallerySnapshot?.bestScore, 2048)

        let rootView = second.makeScreen().makeRootView()
        XCTAssertTrue(rootView.shouldShowBoardSnapshotGalleryCard)

        second.resetAllPlayerProgress()
        XCTAssertEqual(second.boardSnapshotGallerySnapshot?.isEmpty, true)

        defaults.set(Data("corrupted".utf8), forKey: key)
        let broken = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 901),
            userDefaults: defaults,
            boardSnapshotGalleryKey: key
        )
        XCTAssertEqual(broken.lastBoardSnapshotGalleryError, .corruptedData)

        broken.resetBoardSnapshotGallery()
        XCTAssertNil(broken.lastBoardSnapshotGalleryError)
    }
}
#endif
