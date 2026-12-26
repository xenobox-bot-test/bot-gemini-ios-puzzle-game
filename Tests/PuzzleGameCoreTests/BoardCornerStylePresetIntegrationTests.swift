import XCTest
@testable import PuzzleGameCore

final class BoardCornerStylePresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardCornerStylePresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardCornerStylePresetStore: InMemoryBoardCornerStylePresetStore(),
            generator: SeededGenerator(seed: 10171)
        )
        XCTAssertEqual(assembly.boardCornerStylePresetSnapshot, BoardCornerStylePresetSnapshot())

        XCTAssertTrue(assembly.selectBoardCornerStyle(.soft))
        XCTAssertEqual(assembly.boardCornerStylePresetSnapshot?.style, .soft)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardCornerStylePresetSnapshot)
        XCTAssertNil(rootView.boardCornerStylePresetError)
        _ = rootView.body

        rootView.onSelectBoardCornerStyle?(.pillow)
        XCTAssertEqual(assembly.boardCornerStylePresetSnapshot?.style, .pillow)

        rootView.onToggleBoardCornerContinuousCurve?()
        XCTAssertFalse(assembly.boardCornerStylePresetSnapshot?.continuousCurve ?? true)

        rootView.onToggleBoardCornerSyncWithTileCorners?()
        XCTAssertTrue(assembly.boardCornerStylePresetSnapshot?.syncWithTileCorners ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardCornerStylePresetSnapshot, BoardCornerStylePresetSnapshot())
        XCTAssertNil(assembly.lastBoardCornerStylePresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardCornerStylePresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardCornerStylePresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-corner-style-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_corner_style_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10172),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardCornerStylePresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardCornerStyle(.sharp))
        XCTAssertFalse(assembly.setBoardCornerContinuousCurve(false))
        XCTAssertFalse(assembly.setBoardCornerSyncWithTileCorners(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_corner_style_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardCornerStylePresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardCornerStylePreset?()
        XCTAssertNil(assembly.lastBoardCornerStylePresetError)
        XCTAssertEqual(assembly.boardCornerStylePresetSnapshot, BoardCornerStylePresetSnapshot())
    }
    #endif
}
