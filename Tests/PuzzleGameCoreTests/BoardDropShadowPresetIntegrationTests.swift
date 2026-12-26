import XCTest
@testable import PuzzleGameCore

final class BoardDropShadowPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardDropShadowPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardDropShadowPresetStore: InMemoryBoardDropShadowPresetStore(),
            generator: SeededGenerator(seed: 10173)
        )
        XCTAssertEqual(assembly.boardDropShadowPresetSnapshot, BoardDropShadowPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardDropShadowDepth(.ambient))
        XCTAssertEqual(assembly.boardDropShadowPresetSnapshot?.depth, .ambient)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardDropShadowPresetSnapshot)
        XCTAssertNil(rootView.boardDropShadowPresetError)
        _ = rootView.body

        rootView.onSelectBoardDropShadowDepth?(.elevated)
        XCTAssertEqual(assembly.boardDropShadowPresetSnapshot?.depth, .elevated)

        rootView.onToggleBoardDropShadowSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardDropShadowPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleBoardDropShadowTintWithBoardTheme?()
        XCTAssertTrue(assembly.boardDropShadowPresetSnapshot?.tintWithBoardTheme ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardDropShadowPresetSnapshot, BoardDropShadowPresetSnapshot())
        XCTAssertNil(assembly.lastBoardDropShadowPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardDropShadowPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardDropShadowPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-drop-shadow-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_drop_shadow_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10174),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardDropShadowPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardDropShadowDepth(.none))
        XCTAssertFalse(assembly.setBoardDropShadowSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setBoardDropShadowTintWithBoardTheme(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_drop_shadow_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardDropShadowPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardDropShadowPreset?()
        XCTAssertNil(assembly.lastBoardDropShadowPresetError)
        XCTAssertEqual(assembly.boardDropShadowPresetSnapshot, BoardDropShadowPresetSnapshot())
    }
    #endif
}
