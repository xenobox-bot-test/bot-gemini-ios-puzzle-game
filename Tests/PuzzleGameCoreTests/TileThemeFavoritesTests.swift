import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileThemeFavoritesTests: XCTestCase {
    func testSnapshotSanitizesAndControllerTogglesPinsAndCaps() {
        let sanitized = TileThemeFavoritesSnapshot(
            favoriteThemeIDs: ["classic", " classic ", "", "ocean", "forest", "sunset", "mono", "extra"],
            pinnedThemeID: "missing"
        )
        XCTAssertEqual(sanitized.favoriteThemeIDs, ["classic", "ocean", "forest", "sunset", "mono"])
        XCTAssertNil(sanitized.pinnedThemeID)

        let controller = TileThemeFavoritesController()
        XCTAssertFalse(controller.toggleFavorite("  "))
        XCTAssertTrue(controller.toggleFavorite("classic"))
        XCTAssertTrue(controller.toggleFavorite("ocean"))
        XCTAssertTrue(controller.pinTheme("classic"))
        XCTAssertFalse(controller.pinTheme("classic"))
        XCTAssertFalse(controller.pinTheme("missing"))
        XCTAssertEqual(controller.snapshot.pinnedThemeID, "classic")

        XCTAssertTrue(controller.toggleFavorite("classic"))
        XCTAssertNil(controller.snapshot.pinnedThemeID)
        XCTAssertFalse(controller.clearPin())

        for id in ["t1", "t2", "t3", "t4"] {
            XCTAssertTrue(controller.toggleFavorite(id))
        }
        XCTAssertEqual(controller.snapshot.favoriteThemeIDs.count, TileThemeFavoritesSnapshot.maxFavorites)
        XCTAssertFalse(controller.toggleFavorite("overflow"))
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() throws {
        let suiteName = "TileThemeFavoritesTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_theme_favorites.v1"

        let store = UserDefaultsTileThemeFavoritesStore(userDefaults: defaults, key: key)
        let controller = TileThemeFavoritesController(store: store)
        XCTAssertTrue(controller.toggleFavorite("midnight"))
        XCTAssertTrue(controller.pinTheme("midnight"))

        let reloaded = TileThemeFavoritesController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.favoriteThemeIDs, ["midnight"])
        XCTAssertEqual(reloaded.snapshot.pinnedThemeID, "midnight")

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"favoriteThemeIDs":["a","a"],"pinnedThemeID":null}"#.utf8),
            Data(#"{"favoriteThemeIDs":[" "],"pinnedThemeID":null}"#.utf8),
            Data(#"{"favoriteThemeIDs":["a"],"pinnedThemeID":"b"}"#.utf8),
            Data(#"{"favoriteThemeIDs":["1","2","3","4","5","6"],"pinnedThemeID":null}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = TileThemeFavoritesController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.toggleFavorite("classic"))
            XCTAssertFalse(corrupted.pinTheme("classic"))
            XCTAssertFalse(corrupted.clearPin())
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, TileThemeFavoritesSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesAndErrorBanner() {
        let emptyCard = TileThemeFavoritesCardView(snapshot: TileThemeFavoritesSnapshot())
        XCTAssertEqual(emptyCard.visualState, .empty)
        _ = emptyCard.body

        let populatedCard = TileThemeFavoritesCardView(
            snapshot: TileThemeFavoritesSnapshot(favoriteThemeIDs: ["classic", "ocean"]),
            onSelectTheme: { _ in }
        )
        XCTAssertEqual(populatedCard.visualState, .populated)
        _ = populatedCard.body

        let pinnedCard = TileThemeFavoritesCardView(
            snapshot: TileThemeFavoritesSnapshot(favoriteThemeIDs: ["classic", "ocean"], pinnedThemeID: "ocean")
        )
        XCTAssertEqual(pinnedCard.visualState, .pinned)
        XCTAssertTrue(pinnedCard.accessibilitySummary.contains("ocean"))
        _ = pinnedCard.body

        let errorBanner = TileThemeFavoritesErrorBannerView(error: .corruptedData, onReset: {})
        _ = errorBanner.body
    }
    #endif
}
