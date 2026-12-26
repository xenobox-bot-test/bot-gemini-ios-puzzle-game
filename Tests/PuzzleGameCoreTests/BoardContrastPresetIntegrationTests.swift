import XCTest
@testable import PuzzleGameCore

final class BoardContrastPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardContrastPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardContrastPresetStore: InMemoryBoardContrastPresetStore(),
            generator: SeededGenerator(seed: 10041)
        )
        XCTAssertEqual(assembly.boardContrastPresetSnapshot, BoardContrastPresetSnapshot())

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardContrastPresetSnapshot)
        XCTAssertNil(rootView.boardContrastPresetError)
        _ = rootView.body

        rootView.onSelectBoardContrastLevel?(.ultra)
        XCTAssertEqual(assembly.boardContrastPresetSnapshot?.level, .ultra)

        rootView.onToggleBoardContrastBoldLabels?()
        XCTAssertTrue(assembly.boardContrastPresetSnapshot?.boldTileLabels ?? false)

        rootView.onToggleBoardContrastOutlineEmptyCells?()
        XCTAssertTrue(assembly.boardContrastPresetSnapshot?.outlineEmptyCells ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardContrastPresetSnapshot, BoardContrastPresetSnapshot())
        XCTAssertNil(assembly.lastBoardContrastPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardContrastPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardContrastPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-contrast-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_contrast_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10042),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardContrastPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardContrastLevel(.high))
        XCTAssertFalse(assembly.setBoardContrastBoldTileLabels(true))
        XCTAssertFalse(assembly.setBoardContrastOutlineEmptyCells(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_contrast_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardContrastPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardContrastPreset?()
        XCTAssertNil(assembly.lastBoardContrastPresetError)
        XCTAssertEqual(assembly.boardContrastPresetSnapshot, BoardContrastPresetSnapshot())
    }
    #endif
}
