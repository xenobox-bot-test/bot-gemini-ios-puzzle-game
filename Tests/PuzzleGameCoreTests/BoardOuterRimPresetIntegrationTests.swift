import XCTest
@testable import PuzzleGameCore

final class BoardOuterRimPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardOuterRimPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardOuterRimPresetStore: InMemoryBoardOuterRimPresetStore(),
            generator: SeededGenerator(seed: 10193)
        )
        XCTAssertEqual(assembly.boardOuterRimPresetSnapshot, BoardOuterRimPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardOuterRimStyle(.beveled))
        XCTAssertEqual(assembly.boardOuterRimPresetSnapshot?.style, .beveled)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardOuterRimPresetSnapshot)
        XCTAssertNil(rootView.boardOuterRimPresetError)
        _ = rootView.body

        rootView.onSelectBoardOuterRimStyle?(.framed)
        XCTAssertEqual(assembly.boardOuterRimPresetSnapshot?.style, .framed)

        rootView.onToggleBoardOuterRimScaleForCompactWidth?()
        XCTAssertFalse(assembly.boardOuterRimPresetSnapshot?.scaleForCompactWidth ?? true)

        rootView.onToggleBoardOuterRimAccentuateInFocusMode?()
        XCTAssertTrue(assembly.boardOuterRimPresetSnapshot?.accentuateInFocusMode ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardOuterRimPresetSnapshot, BoardOuterRimPresetSnapshot())
        XCTAssertNil(assembly.lastBoardOuterRimPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardOuterRimPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardOuterRimPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-outer-rim-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_outer_rim_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10194),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardOuterRimPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardOuterRimStyle(.none))
        XCTAssertFalse(assembly.setBoardOuterRimScaleForCompactWidth(false))
        XCTAssertFalse(assembly.setBoardOuterRimAccentuateInFocusMode(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_outer_rim_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardOuterRimPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardOuterRimPreset?()
        XCTAssertNil(assembly.lastBoardOuterRimPresetError)
        XCTAssertEqual(assembly.boardOuterRimPresetSnapshot, BoardOuterRimPresetSnapshot())
    }
    #endif
}
