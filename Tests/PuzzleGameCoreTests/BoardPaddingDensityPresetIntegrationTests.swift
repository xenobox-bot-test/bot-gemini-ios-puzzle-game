import XCTest
@testable import PuzzleGameCore

final class BoardPaddingDensityPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardPaddingDensityPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardPaddingDensityPresetStore: InMemoryBoardPaddingDensityPresetStore(),
            generator: SeededGenerator(seed: 10159)
        )
        XCTAssertEqual(assembly.boardPaddingDensityPresetSnapshot, BoardPaddingDensityPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardPaddingDensity(.airy))
        XCTAssertEqual(assembly.boardPaddingDensityPresetSnapshot?.density, .airy)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardPaddingDensityPresetSnapshot)
        XCTAssertNil(rootView.boardPaddingDensityPresetError)
        _ = rootView.body

        rootView.onSelectBoardPaddingDensity?(.tight)
        XCTAssertEqual(assembly.boardPaddingDensityPresetSnapshot?.density, .tight)

        rootView.onToggleBoardPaddingCompactOnSmallScreens?()
        XCTAssertFalse(assembly.boardPaddingDensityPresetSnapshot?.compactOnSmallScreens ?? true)

        rootView.onToggleBoardPaddingMirrorInnerSpacing?()
        XCTAssertTrue(assembly.boardPaddingDensityPresetSnapshot?.mirrorInnerSpacing ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardPaddingDensityPresetSnapshot, BoardPaddingDensityPresetSnapshot())
        XCTAssertNil(assembly.lastBoardPaddingDensityPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardPaddingDensityPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardPaddingDensityPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-padding-density-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_padding_density_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10160),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardPaddingDensityPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardPaddingDensity(.edgeToEdge))
        XCTAssertFalse(assembly.setBoardPaddingCompactOnSmallScreens(false))
        XCTAssertFalse(assembly.setBoardPaddingMirrorInnerSpacing(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_padding_density_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardPaddingDensityPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardPaddingDensityPreset?()
        XCTAssertNil(assembly.lastBoardPaddingDensityPresetError)
        XCTAssertEqual(assembly.boardPaddingDensityPresetSnapshot, BoardPaddingDensityPresetSnapshot())
    }
    #endif
}
