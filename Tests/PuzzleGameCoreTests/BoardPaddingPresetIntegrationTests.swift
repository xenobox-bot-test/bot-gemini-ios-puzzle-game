import XCTest
@testable import PuzzleGameCore

final class BoardPaddingPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardPaddingPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardPaddingPresetStore: InMemoryBoardPaddingPresetStore(),
            generator: SeededGenerator(seed: 10117)
        )
        XCTAssertEqual(assembly.boardPaddingPresetSnapshot, BoardPaddingPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardPaddingOption(.roomy))
        XCTAssertEqual(assembly.boardPaddingPresetSnapshot?.option, .roomy)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardPaddingPresetSnapshot)
        XCTAssertNil(rootView.boardPaddingPresetError)
        _ = rootView.body

        rootView.onSelectBoardPaddingOption?(.tight)
        XCTAssertEqual(assembly.boardPaddingPresetSnapshot?.option, .tight)

        rootView.onToggleBoardPaddingCenterVertically?()
        XCTAssertFalse(assembly.boardPaddingPresetSnapshot?.centerVertically ?? true)

        rootView.onToggleBoardPaddingCompactInLandscape?()
        XCTAssertFalse(assembly.boardPaddingPresetSnapshot?.compactInLandscape ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardPaddingPresetSnapshot, BoardPaddingPresetSnapshot())
        XCTAssertNil(assembly.lastBoardPaddingPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardPaddingPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardPaddingPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-padding-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_padding_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10118),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardPaddingPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardPaddingOption(.focus))
        XCTAssertFalse(assembly.setBoardPaddingCenterVertically(false))
        XCTAssertFalse(assembly.setBoardPaddingCompactInLandscape(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_padding_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardPaddingPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardPaddingPreset?()
        XCTAssertNil(assembly.lastBoardPaddingPresetError)
        XCTAssertEqual(assembly.boardPaddingPresetSnapshot, BoardPaddingPresetSnapshot())
    }
    #endif
}
