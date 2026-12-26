import Foundation
import XCTest
@testable import PuzzleGameCore

final class SessionBookmarkAndMovePaceIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    private func makeTempDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-bookmark-pace-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: url)
        }
        return url
    }

    @available(macOS 11.0, iOS 14.0, *)
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.bookmark.pace.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testAssemblyPersistsBookmarksAndMovePaceIntoRootView() throws {
        let tempDir = try makeTempDirectory()
        let defaults = makeIsolatedDefaults()

        let first = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 5101),
            userDefaults: defaults
        )
        XCTAssertTrue(first.addSessionBookmark(label: "Milestone 512", score: 4200, highestTile: 512, boardSize: 4))
        XCTAssertTrue(first.recordMovePaceSession(moves: 60, durationSeconds: 120))

        let second = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 5102),
            userDefaults: defaults
        )
        let rootView = second.makeScreen().makeRootView()

        XCTAssertEqual(rootView.sessionBookmarkSnapshot?.entries.count, 1)
        XCTAssertEqual(rootView.sessionBookmarkSnapshot?.entries.first?.label, "Milestone 512")
        XCTAssertEqual(rootView.movePaceSnapshot?.totalMoves, 60)
        XCTAssertEqual(rootView.movePaceSnapshot?.averageMovesPerMinute ?? 0, 30.0, accuracy: 0.001)
        XCTAssertEqual(rootView.activeStoreErrorCount, 0)

        let id = rootView.sessionBookmarkSnapshot!.entries[0].id
        rootView.onRemoveSessionBookmark?(id)
        let updatedRoot = second.makeScreen().makeRootView()
        XCTAssertTrue(updatedRoot.sessionBookmarkSnapshot?.entries.isEmpty ?? false)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedBookmarkAndMovePaceSurfaceAndRecover() throws {
        let tempDir = try makeTempDirectory()
        let defaults = makeIsolatedDefaults()
        let corrupt = Data("bad-json".utf8)
        defaults.set(corrupt, forKey: "puzzle_game.session_bookmarks.v1")
        defaults.set(corrupt, forKey: "puzzle_game.move_pace.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 5103),
            userDefaults: defaults
        )
        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.sessionBookmarkError, .corruptedData)
        XCTAssertEqual(rootView.movePaceError, .corruptedData)
        XCTAssertEqual(rootView.activeStoreErrorCount, 2)
        XCTAssertEqual(rootView.storeErrorRecoverySeverity, .multiple)

        rootView.onResetSessionBookmarks?()
        rootView.onResetMovePace?()
        let recovered = assembly.makeScreen().makeRootView()
        XCTAssertNil(recovered.sessionBookmarkError)
        XCTAssertNil(recovered.movePaceError)
        XCTAssertEqual(recovered.activeStoreErrorCount, 0)
        XCTAssertEqual(recovered.storeErrorRecoverySeverity, .none)
    }
    #endif
}
