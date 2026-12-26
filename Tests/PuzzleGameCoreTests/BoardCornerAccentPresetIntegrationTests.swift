import XCTest
@testable import PuzzleGameCore

final class BoardCornerAccentPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardCornerAccentPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardCornerAccentPresetStore: InMemoryBoardCornerAccentPresetStore(),
            generator: SeededGenerator(seed: 10183)
        )
        XCTAssertEqual(assembly.boardCornerAccentPresetSnapshot, BoardCornerAccentPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardCornerAccentStyle(.hairlineTicks))
        XCTAssertEqual(assembly.boardCornerAccentPresetSnapshot?.style, .hairlineTicks)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardCornerAccentPresetSnapshot)
        XCTAssertNil(rootView.boardCornerAccentPresetError)
        _ = rootView.body

        rootView.onSelectBoardCornerAccentStyle?(.chamferedPlates)
        XCTAssertEqual(assembly.boardCornerAccentPresetSnapshot?.style, .chamferedPlates)

        rootView.onToggleBoardCornerAccentTintWithTheme?()
        XCTAssertFalse(assembly.boardCornerAccentPresetSnapshot?.tintWithTheme ?? true)

        rootView.onToggleBoardCornerAccentEmphasizeOnHighScore?()
        XCTAssertTrue(assembly.boardCornerAccentPresetSnapshot?.emphasizeOnHighScore ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardCornerAccentPresetSnapshot, BoardCornerAccentPresetSnapshot())
        XCTAssertNil(assembly.lastBoardCornerAccentPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardCornerAccentPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardCornerAccentPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-corner-accent-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_corner_accent_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10184),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardCornerAccentPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardCornerAccentStyle(.none))
        XCTAssertFalse(assembly.setBoardCornerAccentTintWithTheme(false))
        XCTAssertFalse(assembly.setBoardCornerAccentEmphasizeOnHighScore(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_corner_accent_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardCornerAccentPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardCornerAccentPreset?()
        XCTAssertNil(assembly.lastBoardCornerAccentPresetError)
        XCTAssertEqual(assembly.boardCornerAccentPresetSnapshot, BoardCornerAccentPresetSnapshot())
    }
    #endif
}
