import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardPresetFavoritesIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    private func makeTempDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-board-presets-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: url)
        }
        return url
    }

    @available(macOS 11.0, iOS 14.0, *)
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.board.presets.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testAssemblyViewModelAndRootViewWireBoardPresetFavoritesLifecycle() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 201))
        XCTAssertTrue(assembly.addBoardPresetFavorite(name: "Sprint 5x5", boardSize: 5, focusPreset: .zen))
        XCTAssertEqual(assembly.boardPresetFavoritesSnapshot?.presets.count, 1)
        XCTAssertNil(assembly.lastBoardPresetFavoritesError)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 0)
        XCTAssertNotNil(rootView.onSelectBoardPresetFavorite)
        guard let preset = rootView.boardPresetFavoritesSnapshot?.presets.first else {
            return XCTFail("Expected saved board preset favorite")
        }

        rootView.onSelectBoardPresetFavorite?(preset)
        XCTAssertEqual(assembly.gameViewModel.rootState.selectedSize, .fiveByFive)
        XCTAssertEqual(assembly.focusModeSnapshot?.preset, .zen)

        XCTAssertFalse(assembly.addBoardPresetFavorite(name: "   ", boardSize: 4))
        XCTAssertEqual(assembly.lastBoardPresetFavoritesError, .emptyName)
        let errorRootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(errorRootView.activeStoreErrorCount, 1)
        XCTAssertEqual(errorRootView.boardPresetFavoritesError, .emptyName)

        XCTAssertTrue(assembly.removeBoardPresetFavorite(id: preset.id))
        XCTAssertEqual(assembly.boardPresetFavoritesSnapshot?.presets.count, 0)
        XCTAssertNil(assembly.lastBoardPresetFavoritesError)

        XCTAssertTrue(assembly.addBoardPresetFavorite(name: "Classic 4x4", boardSize: 4))
        assembly.resetAllPlayerProgress()
        let resetRootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(resetRootView.activeStoreErrorCount, 0)
        XCTAssertEqual(resetRootView.boardPresetFavoritesSnapshot?.presets.count, 0)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMakeFileBackedSurfacesCorruptedBoardPresetFavoritesAndClearsOnResetCallback() throws {
        let tempDir = try makeTempDirectory()
        let defaults = makeIsolatedDefaults()
        defaults.set(Data("corrupted-json".utf8), forKey: "puzzle_game.board_preset_favorites.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 202),
            userDefaults: defaults
        )
        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.boardPresetFavoritesError, .corruptedData)
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertNotNil(rootView.onResetBoardPresetFavorites)

        rootView.onResetBoardPresetFavorites?()
        let recovered = assembly.makeScreen().makeRootView()
        XCTAssertNil(recovered.boardPresetFavoritesError)
        XCTAssertEqual(recovered.activeStoreErrorCount, 0)
    }
    #endif
}
