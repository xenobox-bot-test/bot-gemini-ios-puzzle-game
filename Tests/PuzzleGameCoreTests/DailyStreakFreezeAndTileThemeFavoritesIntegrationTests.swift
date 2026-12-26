import XCTest
@testable import PuzzleGameCore

final class DailyStreakFreezeAndTileThemeFavoritesIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testFreezeAndFavoritesHappyPathAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            dailyStreakFreezeStore: InMemoryDailyStreakFreezeStore(),
            tileThemeFavoritesStore: InMemoryTileThemeFavoritesStore(),
            generator: SeededGenerator(seed: 9801)
        )

        XCTAssertTrue(assembly.grantDailyStreakFreezeCharge())
        XCTAssertEqual(assembly.dailyStreakFreezeSnapshot?.availableCharges, 2)
        XCTAssertTrue(assembly.applyDailyStreakFreeze(dateKey: "2026-12-26"))
        XCTAssertEqual(assembly.dailyStreakFreezeSnapshot?.availableCharges, 1)
        XCTAssertTrue(assembly.dailyStreakFreezeSnapshot?.isActive(on: "2026-12-26") ?? false)

        XCTAssertTrue(assembly.toggleFavoriteTileTheme("ocean"))
        XCTAssertTrue(assembly.toggleFavoriteTileTheme("midnight"))
        XCTAssertTrue(assembly.pinFavoriteTileTheme("ocean"))
        XCTAssertEqual(assembly.tileThemeFavoritesSnapshot?.pinnedThemeID, "ocean")

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.dailyStreakFreezeSnapshot)
        XCTAssertNil(rootView.dailyStreakFreezeError)
        XCTAssertNotNil(rootView.tileThemeFavoritesSnapshot)
        XCTAssertNil(rootView.tileThemeFavoritesError)
        _ = rootView.body

        rootView.onSelectFavoriteTileTheme?("midnight")
        XCTAssertEqual(assembly.tileThemeFavoritesSnapshot?.pinnedThemeID, "midnight")

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.dailyStreakFreezeSnapshot, DailyStreakFreezeSnapshot())
        XCTAssertNil(assembly.lastDailyStreakFreezeError)
        XCTAssertEqual(assembly.tileThemeFavoritesSnapshot, TileThemeFavoritesSnapshot())
        XCTAssertNil(assembly.lastTileThemeFavoritesError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStoresPreserveErrorsAndRecoverOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FreezeAndFavoritesIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "FreezeAndFavoritesIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedFreeze = Data("corrupt-streak-freeze".utf8)
        let corruptedFavorites = Data("corrupt-theme-favorites".utf8)
        defaults.set(corruptedFreeze, forKey: "puzzle_game.daily_streak_freeze.v1")
        defaults.set(corruptedFavorites, forKey: "puzzle_game.tile_theme_favorites.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 9802),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastDailyStreakFreezeError, .corruptedData)
        XCTAssertEqual(assembly.lastTileThemeFavoritesError, .corruptedData)

        XCTAssertFalse(assembly.applyDailyStreakFreeze(dateKey: "2026-12-26"))
        XCTAssertFalse(assembly.grantDailyStreakFreezeCharge())
        XCTAssertFalse(assembly.toggleFavoriteTileTheme("ocean"))
        XCTAssertFalse(assembly.pinFavoriteTileTheme("ocean"))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.daily_streak_freeze.v1"), corruptedFreeze)
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_theme_favorites.v1"), corruptedFavorites)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 2)
        XCTAssertEqual(rootView.dailyStreakFreezeError, .corruptedData)
        XCTAssertEqual(rootView.tileThemeFavoritesError, .corruptedData)
        _ = rootView.body

        rootView.onResetDailyStreakFreeze?()
        XCTAssertNil(assembly.lastDailyStreakFreezeError)
        XCTAssertEqual(assembly.lastTileThemeFavoritesError, .corruptedData)

        rootView.onResetTileThemeFavorites?()
        XCTAssertNil(assembly.lastTileThemeFavoritesError)
        XCTAssertEqual(assembly.dailyStreakFreezeSnapshot, DailyStreakFreezeSnapshot())
        XCTAssertEqual(assembly.tileThemeFavoritesSnapshot, TileThemeFavoritesSnapshot())
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testStandardGamePassesUtcDateKeyToStreakFreezeCardAfterUseFreeze() {
        let assembly = PuzzleGameAppAssembly(
            dailyStreakFreezeStore: InMemoryDailyStreakFreezeStore(),
            generator: SeededGenerator(seed: 9803)
        )
        let initialRootView = assembly.makeScreen().makeRootView()
        XCTAssertNil(initialRootView.dailyDateIdentifier)
        let dateKey = initialRootView.dailyStreakFreezeCurrentDateKey ?? ""
        XCTAssertFalse(dateKey.isEmpty)

        initialRootView.onUseDailyStreakFreeze?()
        let updatedRootView = assembly.makeScreen().makeRootView()
        let snapshot = updatedRootView.dailyStreakFreezeSnapshot
        XCTAssertNotNil(snapshot)
        XCTAssertEqual(updatedRootView.dailyStreakFreezeCurrentDateKey, dateKey)
        XCTAssertTrue(snapshot?.isActive(on: dateKey) ?? false)

        if let snapshot {
            let card = DailyStreakFreezeCardView(
                snapshot: snapshot,
                currentDateKey: updatedRootView.dailyStreakFreezeCurrentDateKey ?? ""
            )
            XCTAssertEqual(card.visualState, .activeToday)
            _ = card.body
        }
    }
    #endif
}
