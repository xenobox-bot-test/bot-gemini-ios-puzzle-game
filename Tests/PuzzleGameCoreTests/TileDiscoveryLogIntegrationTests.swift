import XCTest
@testable import PuzzleGameCore

final class TileDiscoveryLogIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testValidMoveAutoRecordsBoardTilesAndResetAllClearsLog() {
        let store = InMemoryTileDiscoveryLogStore()
        let assembly = PuzzleGameAppAssembly(
            tileDiscoveryLogStore: store,
            generator: SeededGenerator(seed: 9401)
        )
        let viewModel = assembly.gameViewModel
        XCTAssertEqual(viewModel.tileDiscoveryLogSnapshot?.totalUniqueTiles, 0)

        viewModel.send(.move(.left))
        viewModel.send(.finishAnimation)

        if let snapshot = viewModel.tileDiscoveryLogSnapshot {
            XCTAssertGreaterThan(snapshot.totalUniqueTiles, 0)
            XCTAssertGreaterThanOrEqual(snapshot.highestDiscoveredTile, 2)
        } else {
            XCTFail("Expected tileDiscoveryLogSnapshot to be populated")
        }

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileDiscoveryLogSnapshot)
        XCTAssertNil(rootView.tileDiscoveryLogError)
        _ = rootView.body

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileDiscoveryLogSnapshot, TileDiscoveryLogSnapshot())
        XCTAssertNil(assembly.lastTileDiscoveryLogError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStoreSurfacesErrorAndRecoversViaRootViewReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileDiscoveryLogIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileDiscoveryLogIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.tile_discovery_log.v1"
        defaults.set(Data("corrupt-json".utf8), forKey: key)

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 9402),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileDiscoveryLogError, .corruptedData)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileDiscoveryLogError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileDiscoveryLog?()
        XCTAssertNil(assembly.lastTileDiscoveryLogError)
        XCTAssertEqual(assembly.tileDiscoveryLogSnapshot, TileDiscoveryLogSnapshot())
    }
    #endif

    func testRootViewAppliesDimmingOnlyToDiscoveryCardAndNotErrorBanner() throws {
        let rootViewURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Sources/PuzzleGameCore/PuzzleRootView.swift")
        let source = try String(contentsOf: rootViewURL, encoding: .utf8)

        let expectedCardBlock = [
            "            if let tileDiscoveryLogSnapshot {",
            "                TileDiscoveryLogCardView(snapshot: tileDiscoveryLogSnapshot)",
            "                    .opacity(secondaryChromeOpacity)",
            "            }"
        ].joined(separator: "\n")
        XCTAssertTrue(source.contains(expectedCardBlock))

        let expectedErrorBlock = [
            "            if let tileDiscoveryLogError {",
            "                TileDiscoveryLogErrorBannerView(",
            "                    error: tileDiscoveryLogError,",
            "                    onReset: onResetTileDiscoveryLog",
            "                )",
            "            }"
        ].joined(separator: "\n")
        XCTAssertTrue(source.contains(expectedErrorBlock))
    }
}
