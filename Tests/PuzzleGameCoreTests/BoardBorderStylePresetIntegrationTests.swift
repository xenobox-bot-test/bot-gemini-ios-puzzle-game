import XCTest
@testable import PuzzleGameCore

final class BoardBorderStylePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardBorderStylePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardBorderStylePresetStore: InMemoryBoardBorderStylePresetStore(),
            generator: SeededGenerator(seed: 10149)
        )
        XCTAssertEqual(assembly.boardBorderStylePresetSnapshot, BoardBorderStylePresetSnapshot())

        XCTAssertTrue(assembly.selectBoardBorderStyle(.doubleFrame))
        XCTAssertEqual(assembly.boardBorderStylePresetSnapshot?.style, .doubleFrame)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardBorderStylePresetSnapshot)
        XCTAssertNil(rootView.boardBorderStylePresetError)
        _ = rootView.body

        rootView.onSelectBoardBorderStyle?(.bevel)
        XCTAssertEqual(assembly.boardBorderStylePresetSnapshot?.style, .bevel)

        rootView.onToggleBoardBorderAdaptToHighContrast?()
        XCTAssertFalse(assembly.boardBorderStylePresetSnapshot?.adaptToHighContrast ?? true)

        rootView.onToggleBoardBorderMatchBoardThemeTint?()
        XCTAssertFalse(assembly.boardBorderStylePresetSnapshot?.matchBoardThemeTint ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardBorderStylePresetSnapshot, BoardBorderStylePresetSnapshot())
        XCTAssertNil(assembly.lastBoardBorderStylePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardBorderStylePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardBorderStylePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-border-style-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_border_style_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10150),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardBorderStylePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardBorderStyle(.none))
        XCTAssertFalse(assembly.setBoardBorderAdaptToHighContrast(false))
        XCTAssertFalse(assembly.setBoardBorderMatchBoardThemeTint(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_border_style_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardBorderStylePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardBorderStylePreset?()
        XCTAssertNil(assembly.lastBoardBorderStylePresetError)
        XCTAssertEqual(assembly.boardBorderStylePresetSnapshot, BoardBorderStylePresetSnapshot())
    }
    #endif
}
