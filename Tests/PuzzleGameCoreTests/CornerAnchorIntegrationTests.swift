import Foundation
import XCTest
@testable import PuzzleGameCore

final class CornerAnchorIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    private func makeTempDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-corner-anchor-int-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: url)
        }
        return url
    }

    @available(macOS 11.0, iOS 14.0, *)
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.corner.anchor.int.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testAssemblyPersistsCornerAnchorIntoRootView() throws {
        let tempDir = try makeTempDirectory()
        let defaults = makeIsolatedDefaults()

        let first = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 6101),
            userDefaults: defaults
        )
        XCTAssertTrue(first.selectPreferredCornerAnchor(.topLeft))
        XCTAssertTrue(first.recordCornerAnchorCheck(isHighestTileAnchored: true))

        let second = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 6102),
            userDefaults: defaults
        )
        let rootView = second.makeScreen().makeRootView()
        XCTAssertEqual(rootView.cornerAnchorSnapshot?.preferredCorner, .topLeft)
        XCTAssertEqual(rootView.cornerAnchorSnapshot?.anchoredCount, 1)
        XCTAssertEqual(rootView.activeStoreErrorCount, 0)

        rootView.onSelectCornerAnchor?(.bottomRight)
        let updated = second.makeScreen().makeRootView()
        XCTAssertEqual(updated.cornerAnchorSnapshot?.preferredCorner, .bottomRight)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedCornerAnchorSurfacesAndRecovers() throws {
        let tempDir = try makeTempDirectory()
        let defaults = makeIsolatedDefaults()
        defaults.set(Data("bad-json".utf8), forKey: "puzzle_game.corner_anchor.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 6103),
            userDefaults: defaults
        )
        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.cornerAnchorError, .corruptedData)
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.storeErrorRecoverySeverity, .single)

        rootView.onResetCornerAnchor?()
        let recovered = assembly.makeScreen().makeRootView()
        XCTAssertNil(recovered.cornerAnchorError)
        XCTAssertEqual(recovered.activeStoreErrorCount, 0)
        XCTAssertEqual(recovered.storeErrorRecoverySeverity, .none)
    }
    #endif
}
