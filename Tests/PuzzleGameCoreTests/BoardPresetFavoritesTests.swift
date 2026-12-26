import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardPresetFavoritesTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.board.presets.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testAddPersistRemoveAndResetPresets() {
        let defaults = makeIsolatedDefaults()
        let key = "test.board_presets.v1"
        let store = UserDefaultsBoardPresetFavoritesStore(userDefaults: defaults, key: key)
        let controller = BoardPresetFavoritesController(store: store)

        XCTAssertTrue(controller.addPreset(name: "Zen 4x4", boardSize: 4, focusPreset: .zen))
        XCTAssertEqual(controller.snapshot.presets.count, 1)

        let reloaded = BoardPresetFavoritesController(store: store)
        XCTAssertEqual(reloaded.snapshot.presets.first?.name, "Zen 4x4")
        XCTAssertEqual(reloaded.snapshot.presets.first?.focusPreset, .zen)

        let id = reloaded.snapshot.presets[0].id
        XCTAssertTrue(reloaded.removePreset(id: id))
        XCTAssertTrue(reloaded.snapshot.presets.isEmpty)

        reloaded.reset()
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationAndCorruptedDataErrors() {
        let defaults = makeIsolatedDefaults()
        let key = "test.board_presets.corrupt.v1"
        defaults.set(Data("broken".utf8), forKey: key)

        let corruptController = BoardPresetFavoritesController(
            store: UserDefaultsBoardPresetFavoritesStore(userDefaults: defaults, key: key)
        )
        XCTAssertEqual(corruptController.lastError, .corruptedData)
        corruptController.reset()
        XCTAssertNil(corruptController.lastError)

        let limited = BoardPresetFavoritesController(
            store: InMemoryBoardPresetFavoritesStore(initialSnapshot: BoardPresetFavoritesSnapshot(maxPresets: 2))
        )
        XCTAssertFalse(limited.addPreset(name: "   ", boardSize: 4))
        XCTAssertEqual(limited.lastError, .emptyName)
        XCTAssertTrue(limited.addPreset(name: "Speed", boardSize: 4, focusPreset: .competition))
        XCTAssertFalse(limited.addPreset(name: "speed", boardSize: 5))
        XCTAssertEqual(limited.lastError, .duplicateName)
        XCTAssertTrue(limited.addPreset(name: "Large", boardSize: 6))
        XCTAssertFalse(limited.addPreset(name: "Third", boardSize: 4))
        XCTAssertEqual(limited.lastError, .limitReached(maxPresets: 2))
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardVisualStatesAndAccessibilitySummary() {
        let empty = BoardPresetFavoritesCardView(snapshot: BoardPresetFavoritesSnapshot())
        XCTAssertEqual(empty.visualState, .empty)
        XCTAssertEqual(empty.accessibilitySummary, "No favorite board presets saved")

        let preset = BoardPresetFavorite(name: "Classic", boardSize: 4)
        let populated = BoardPresetFavoritesCardView(
            snapshot: BoardPresetFavoritesSnapshot(presets: [preset], maxPresets: 2)
        )
        XCTAssertEqual(populated.visualState, .populated)
        XCTAssertEqual(populated.accessibilitySummary, "1 favorite board preset saved")

        let full = BoardPresetFavoritesCardView(
            snapshot: BoardPresetFavoritesSnapshot(presets: [preset, BoardPresetFavorite(name: "Zen", boardSize: 5, focusPreset: .zen)], maxPresets: 2)
        )
        XCTAssertEqual(full.visualState, .full)
        XCTAssertEqual(full.accessibilitySummary, "Favorite board presets full, 2 of 2 saved")
    }
    #endif
}
