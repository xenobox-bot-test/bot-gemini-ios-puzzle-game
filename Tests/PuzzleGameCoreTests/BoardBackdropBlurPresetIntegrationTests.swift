import XCTest
@testable import PuzzleGameCore

final class BoardBackdropBlurPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardBackdropBlurPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardBackdropBlurPresetStore: InMemoryBoardBackdropBlurPresetStore(),
            generator: SeededGenerator(seed: 10163)
        )
        XCTAssertEqual(assembly.boardBackdropBlurPresetSnapshot, BoardBackdropBlurPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardBackdropBlurStyle(.frosted))
        XCTAssertEqual(assembly.boardBackdropBlurPresetSnapshot?.style, .frosted)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardBackdropBlurPresetSnapshot)
        XCTAssertNil(rootView.boardBackdropBlurPresetError)
        _ = rootView.body

        rootView.onSelectBoardBackdropBlurStyle?(.deep)
        XCTAssertEqual(assembly.boardBackdropBlurPresetSnapshot?.style, .deep)

        rootView.onToggleBoardBackdropBlurRespectReduceTransparency?()
        XCTAssertFalse(assembly.boardBackdropBlurPresetSnapshot?.respectReduceTransparency ?? true)

        rootView.onToggleBoardBackdropBlurTintWithThemeColor?()
        XCTAssertTrue(assembly.boardBackdropBlurPresetSnapshot?.tintWithThemeColor ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardBackdropBlurPresetSnapshot, BoardBackdropBlurPresetSnapshot())
        XCTAssertNil(assembly.lastBoardBackdropBlurPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardBackdropBlurPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardBackdropBlurPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-backdrop-blur-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_backdrop_blur_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10164),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardBackdropBlurPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardBackdropBlurStyle(.off))
        XCTAssertFalse(assembly.setBoardBackdropBlurRespectReduceTransparency(false))
        XCTAssertFalse(assembly.setBoardBackdropBlurTintWithThemeColor(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_backdrop_blur_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardBackdropBlurPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardBackdropBlurPreset?()
        XCTAssertNil(assembly.lastBoardBackdropBlurPresetError)
        XCTAssertEqual(assembly.boardBackdropBlurPresetSnapshot, BoardBackdropBlurPresetSnapshot())
    }
    #endif
}
