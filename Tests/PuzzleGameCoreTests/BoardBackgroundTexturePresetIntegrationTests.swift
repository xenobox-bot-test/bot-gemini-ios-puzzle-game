import XCTest
@testable import PuzzleGameCore

final class BoardBackgroundTexturePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardBackgroundTexturePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardBackgroundTexturePresetStore: InMemoryBoardBackgroundTexturePresetStore(),
            generator: SeededGenerator(seed: 10121)
        )
        XCTAssertEqual(assembly.boardBackgroundTexturePresetSnapshot, BoardBackgroundTexturePresetSnapshot())

        XCTAssertTrue(assembly.selectBoardBackgroundTexture(.brushed))
        XCTAssertEqual(assembly.boardBackgroundTexturePresetSnapshot?.texture, .brushed)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardBackgroundTexturePresetSnapshot)
        XCTAssertNil(rootView.boardBackgroundTexturePresetError)
        _ = rootView.body

        rootView.onSelectBoardBackgroundTexture?(.linen)
        XCTAssertEqual(assembly.boardBackgroundTexturePresetSnapshot?.texture, .linen)

        rootView.onToggleBoardBackgroundHighContrastSoftening?()
        XCTAssertFalse(assembly.boardBackgroundTexturePresetSnapshot?.highContrastSoftening ?? true)

        rootView.onToggleBoardBackgroundMatchSystemAppearance?()
        XCTAssertFalse(assembly.boardBackgroundTexturePresetSnapshot?.matchSystemAppearance ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardBackgroundTexturePresetSnapshot, BoardBackgroundTexturePresetSnapshot())
        XCTAssertNil(assembly.lastBoardBackgroundTexturePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardBackgroundTexturePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardBackgroundTexturePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-background-texture".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_background_texture_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10122),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardBackgroundTexturePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardBackgroundTexture(.solid))
        XCTAssertFalse(assembly.setBoardBackgroundHighContrastSoftening(false))
        XCTAssertFalse(assembly.setBoardBackgroundMatchSystemAppearance(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_background_texture_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardBackgroundTexturePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardBackgroundTexturePreset?()
        XCTAssertNil(assembly.lastBoardBackgroundTexturePresetError)
        XCTAssertEqual(assembly.boardBackgroundTexturePresetSnapshot, BoardBackgroundTexturePresetSnapshot())
    }
    #endif
}
