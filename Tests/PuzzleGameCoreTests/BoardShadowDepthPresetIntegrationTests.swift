import XCTest
@testable import PuzzleGameCore

final class BoardShadowDepthPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardShadowDepthPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardShadowDepthPresetStore: InMemoryBoardShadowDepthPresetStore(),
            generator: SeededGenerator(seed: 10223)
        )
        XCTAssertEqual(assembly.boardShadowDepthPresetSnapshot, BoardShadowDepthPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardShadowDepth(.standard))
        XCTAssertEqual(assembly.boardShadowDepthPresetSnapshot?.depth, .standard)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardShadowDepthPresetSnapshot)
        XCTAssertNil(rootView.boardShadowDepthPresetError)
        _ = rootView.body

        rootView.onSelectBoardShadowDepth?(.deep)
        XCTAssertEqual(assembly.boardShadowDepthPresetSnapshot?.depth, .deep)

        rootView.onToggleBoardShadowDepthSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardShadowDepthPresetSnapshot?.softenInDarkMode ?? true)

        rootView.onToggleBoardShadowDepthFlattenInLowPowerMode?()
        XCTAssertFalse(assembly.boardShadowDepthPresetSnapshot?.flattenInLowPowerMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardShadowDepthPresetSnapshot, BoardShadowDepthPresetSnapshot())
        XCTAssertNil(assembly.lastBoardShadowDepthPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardShadowDepthPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardShadowDepthPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-shadow-depth-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_shadow_depth_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10224),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardShadowDepthPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardShadowDepth(.off))
        XCTAssertFalse(assembly.setBoardShadowDepthSoftenInDarkMode(false))
        XCTAssertFalse(assembly.setBoardShadowDepthFlattenInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_shadow_depth_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardShadowDepthPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardShadowDepthPreset?()
        XCTAssertNil(assembly.lastBoardShadowDepthPresetError)
        XCTAssertEqual(assembly.boardShadowDepthPresetSnapshot, BoardShadowDepthPresetSnapshot())
    }
    #endif
}
