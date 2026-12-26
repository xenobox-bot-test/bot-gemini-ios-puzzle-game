import XCTest
@testable import PuzzleGameCore

final class BoardFrameThicknessPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardFrameThicknessPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardFrameThicknessPresetStore: InMemoryBoardFrameThicknessPresetStore(),
            generator: SeededGenerator(seed: 10181)
        )
        XCTAssertEqual(assembly.boardFrameThicknessPresetSnapshot, BoardFrameThicknessPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardFrameThickness(.hairline))
        XCTAssertEqual(assembly.boardFrameThicknessPresetSnapshot?.thickness, .hairline)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardFrameThicknessPresetSnapshot)
        XCTAssertNil(rootView.boardFrameThicknessPresetError)
        _ = rootView.body

        rootView.onSelectBoardFrameThickness?(.chunky)
        XCTAssertEqual(assembly.boardFrameThicknessPresetSnapshot?.thickness, .chunky)

        rootView.onToggleBoardFrameThicknessAdaptForCompactWidth?()
        XCTAssertFalse(assembly.boardFrameThicknessPresetSnapshot?.adaptForCompactWidth ?? true)

        rootView.onToggleBoardFrameThicknessHighContrastStroke?()
        XCTAssertTrue(assembly.boardFrameThicknessPresetSnapshot?.highContrastStroke ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardFrameThicknessPresetSnapshot, BoardFrameThicknessPresetSnapshot())
        XCTAssertNil(assembly.lastBoardFrameThicknessPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardFrameThicknessPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardFrameThicknessPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-frame-thickness-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_frame_thickness_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10182),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardFrameThicknessPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardFrameThickness(.none))
        XCTAssertFalse(assembly.setBoardFrameThicknessAdaptForCompactWidth(false))
        XCTAssertFalse(assembly.setBoardFrameThicknessHighContrastStroke(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_frame_thickness_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardFrameThicknessPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardFrameThicknessPreset?()
        XCTAssertNil(assembly.lastBoardFrameThicknessPresetError)
        XCTAssertEqual(assembly.boardFrameThicknessPresetSnapshot, BoardFrameThicknessPresetSnapshot())
    }
    #endif
}
