import XCTest
@testable import PuzzleGameCore

final class TileShadowDepthIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileShadowDepthHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            tileShadowDepthStore: InMemoryTileShadowDepthStore(),
            generator: SeededGenerator(seed: 10115)
        )
        XCTAssertEqual(assembly.tileShadowDepthSnapshot, TileShadowDepthSnapshot())

        XCTAssertTrue(assembly.selectTileShadowLevel(.deep))
        XCTAssertEqual(assembly.tileShadowDepthSnapshot?.level, .deep)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.tileShadowDepthSnapshot)
        XCTAssertNil(rootView.tileShadowDepthError)
        _ = rootView.body

        rootView.onSelectTileShadowLevel?(.medium)
        XCTAssertEqual(assembly.tileShadowDepthSnapshot?.level, .medium)

        rootView.onToggleTileShadowBoostHighValueTiles?()
        XCTAssertFalse(assembly.tileShadowDepthSnapshot?.boostHighValueTiles ?? true)

        rootView.onToggleTileShadowSoftenInDarkMode?()
        XCTAssertTrue(assembly.tileShadowDepthSnapshot?.softenInDarkMode ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.tileShadowDepthSnapshot, TileShadowDepthSnapshot())
        XCTAssertNil(assembly.lastTileShadowDepthError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TileShadowDepthIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "TileShadowDepthIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-tile-shadow-depth".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.tile_shadow_depth.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10116),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastTileShadowDepthError, .corruptedData)

        XCTAssertFalse(assembly.selectTileShadowLevel(.deep))
        XCTAssertFalse(assembly.setTileShadowBoostHighValueTiles(false))
        XCTAssertFalse(assembly.setTileShadowSoftenInDarkMode(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.tile_shadow_depth.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.tileShadowDepthError, .corruptedData)
        _ = rootView.body

        rootView.onResetTileShadowDepth?()
        XCTAssertNil(assembly.lastTileShadowDepthError)
        XCTAssertEqual(assembly.tileShadowDepthSnapshot, TileShadowDepthSnapshot())
    }
    #endif
}
