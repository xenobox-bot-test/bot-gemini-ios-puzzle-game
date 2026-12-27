import Foundation
import XCTest
@testable import PuzzleGameCore

final class TilePalettePresetCatalogTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.tile.palette.preset.catalog.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testSelectUnlockFavoriteAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.tile_palette_preset_catalog.v1"
        let store = UserDefaultsTilePalettePresetCatalogStore(userDefaults: defaults, key: key)
        let controller = TilePalettePresetCatalogController(store: store)

        XCTAssertEqual(controller.snapshot.selectedPreset, .classic)
        XCTAssertFalse(controller.selectPreset(.sunset))
        XCTAssertEqual(controller.lastError, .presetLocked)
        XCTAssertFalse(controller.toggleFavorite(.sunset))
        XCTAssertEqual(controller.lastError, .presetLocked)

        XCTAssertTrue(controller.unlockPreset(.sunset))
        XCTAssertTrue(controller.selectPreset(.sunset))
        XCTAssertTrue(controller.toggleFavorite(.sunset))
        XCTAssertTrue(controller.snapshot.isFavorite(.sunset))
        XCTAssertNil(controller.lastError)

        let reloaded = TilePalettePresetCatalogController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        XCTAssertTrue(reloaded.toggleFavorite(.sunset))
        XCTAssertFalse(reloaded.snapshot.isFavorite(.sunset))

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, TilePalettePresetCatalogSnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testCorruptedDataAndInvalidFavoritesProtection() throws {
        let defaults = makeIsolatedDefaults()
        let key = "test.tile_palette_preset_catalog.corrupt.v1"
        let broken = Data("broken".utf8)
        defaults.set(broken, forKey: key)

        let store = UserDefaultsTilePalettePresetCatalogStore(userDefaults: defaults, key: key)
        let controller = TilePalettePresetCatalogController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.selectPreset(.oceanic))
        XCTAssertFalse(controller.unlockPreset(.sunset))
        XCTAssertFalse(controller.toggleFavorite(.classic))
        XCTAssertEqual(defaults.data(forKey: key), broken)

        let dupFavorites = TilePalettePresetCatalogSnapshot(
            selectedPreset: .classic,
            unlockedPresets: TilePalettePreset.defaultUnlocked,
            favoritePresetIDs: ["classic", "classic"]
        )
        let dupData = try JSONEncoder().encode(dupFavorites)
        defaults.set(dupData, forKey: key)
        let dupController = TilePalettePresetCatalogController(store: store)
        XCTAssertEqual(dupController.lastError, .corruptedData)
        XCTAssertEqual(defaults.data(forKey: key), dupData)

        let badFavorite = TilePalettePresetCatalogSnapshot(
            selectedPreset: .classic,
            unlockedPresets: TilePalettePreset.defaultUnlocked,
            favoritePresetIDs: ["unknown_palette"]
        )
        let badData = try JSONEncoder().encode(badFavorite)
        defaults.set(badData, forKey: key)
        let badController = TilePalettePresetCatalogController(store: store)
        XCTAssertEqual(badController.lastError, .corruptedData)
        XCTAssertEqual(defaults.data(forKey: key), badData)
    }

    func testNoOpActionsSkipSaveAndPreserveLastError() {
        final class CountingStore: TilePalettePresetCatalogStore {
            var stored: TilePalettePresetCatalogSnapshot?
            var saveCalls = 0
            var saveError: Error?

            func load() throws -> TilePalettePresetCatalogSnapshot? {
                stored
            }

            func save(_ snapshot: TilePalettePresetCatalogSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = nil
                saveError = nil
            }
        }

        let store = CountingStore()
        let controller = TilePalettePresetCatalogController(store: store)
        XCTAssertFalse(controller.selectPreset(.classic))
        XCTAssertFalse(controller.unlockPreset(.oceanic))
        XCTAssertEqual(store.saveCalls, 0)

        store.saveError = TilePalettePresetCatalogError.saveFailed
        XCTAssertFalse(controller.selectPreset(.oceanic))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, 1)

        store.saveError = nil
        XCTAssertFalse(controller.selectPreset(.classic))
        XCTAssertFalse(controller.unlockPreset(.classic))
        XCTAssertEqual(store.saveCalls, 1)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.selectPreset(.oceanic))
        XCTAssertEqual(store.saveCalls, 2)
        XCTAssertNil(controller.lastError)
    }

    func testLoadRejectsLockedFavoritePresetID() throws {
        let defaults = makeIsolatedDefaults()
        let key = "test.tile_palette_preset_catalog.locked_favorite.v1"
        let store = UserDefaultsTilePalettePresetCatalogStore(userDefaults: defaults, key: key)

        let invalidSnapshot = TilePalettePresetCatalogSnapshot(
            selectedPreset: .classic,
            unlockedPresets: TilePalettePreset.defaultUnlocked,
            favoritePresetIDs: [TilePalettePreset.sunset.rawValue]
        )
        let data = try JSONEncoder().encode(invalidSnapshot)
        defaults.set(data, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? TilePalettePresetCatalogError, .corruptedData)
        }
        let controller = TilePalettePresetCatalogController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(controller.snapshot, TilePalettePresetCatalogSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardAndErrorBannerViews() {
        var selected: TilePalettePreset?
        let defaultCard = TilePalettePresetCatalogCardView(
            snapshot: TilePalettePresetCatalogSnapshot(),
            onSelectPreset: { selected = $0 }
        )
        XCTAssertEqual(defaultCard.visualState, .defaultOnly)
        defaultCard.onSelectPreset?(.oceanic)
        XCTAssertEqual(selected, .oceanic)
        _ = defaultCard.body

        let customCard = TilePalettePresetCatalogCardView(
            snapshot: TilePalettePresetCatalogSnapshot(selectedPreset: .oceanic, favoritePresetIDs: ["oceanic"])
        )
        XCTAssertEqual(customCard.visualState, .customized)
        _ = customCard.body

        let banner = TilePalettePresetCatalogErrorBannerView(error: .presetLocked, onReset: {})
        _ = banner.body
    }
    #endif
}
