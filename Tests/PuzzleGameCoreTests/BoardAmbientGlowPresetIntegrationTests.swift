import XCTest
@testable import PuzzleGameCore

final class BoardAmbientGlowPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardAmbientGlowPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardAmbientGlowPresetStore: InMemoryBoardAmbientGlowPresetStore(),
            generator: SeededGenerator(seed: 10271)
        )
        XCTAssertEqual(assembly.boardAmbientGlowPresetSnapshot, BoardAmbientGlowPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardAmbientGlowStyle(.warm))
        XCTAssertEqual(assembly.boardAmbientGlowPresetSnapshot?.style, .warm)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardAmbientGlowPresetSnapshot)
        XCTAssertNil(rootView.boardAmbientGlowPresetError)
        _ = rootView.body

        rootView.onSelectBoardAmbientGlowStyle?(.vivid)
        XCTAssertEqual(assembly.boardAmbientGlowPresetSnapshot?.style, .vivid)

        rootView.onToggleBoardAmbientGlowFollowScoreTier?()
        XCTAssertFalse(assembly.boardAmbientGlowPresetSnapshot?.followScoreTier ?? true)

        rootView.onToggleBoardAmbientGlowSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardAmbientGlowPresetSnapshot?.softenInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardAmbientGlowPresetSnapshot, BoardAmbientGlowPresetSnapshot())
        XCTAssertNil(assembly.lastBoardAmbientGlowPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardAmbientGlowPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardAmbientGlowPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.board_ambient_glow_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_ambient_glow_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10272),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardAmbientGlowPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardAmbientGlowStyle(.off))
        XCTAssertFalse(assembly.setBoardAmbientGlowFollowScoreTier(false))
        XCTAssertFalse(assembly.setBoardAmbientGlowSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_ambient_glow_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardAmbientGlowPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardAmbientGlowPreset?()
        XCTAssertNil(assembly.lastBoardAmbientGlowPresetError)
        XCTAssertEqual(assembly.boardAmbientGlowPresetSnapshot, BoardAmbientGlowPresetSnapshot())
    }
    #endif
}
