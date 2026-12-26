import XCTest
@testable import PuzzleGameCore

final class BoardOuterShadowPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardOuterShadowPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardOuterShadowPresetStore: InMemoryBoardOuterShadowPresetStore(),
            generator: SeededGenerator(seed: 10371)
        )
        XCTAssertEqual(assembly.boardOuterShadowPresetSnapshot, BoardOuterShadowPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardOuterShadowStyle(.grounded))
        XCTAssertEqual(assembly.boardOuterShadowPresetSnapshot?.style, .grounded)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardOuterShadowPresetSnapshot)
        XCTAssertNil(rootView.boardOuterShadowPresetError)
        _ = rootView.body

        rootView.onSelectBoardOuterShadowStyle?(.deep)
        XCTAssertEqual(assembly.boardOuterShadowPresetSnapshot?.style, .deep)

        rootView.onToggleBoardOuterShadowLiftOnActiveMove?()
        XCTAssertFalse(assembly.boardOuterShadowPresetSnapshot?.liftOnActiveMove ?? true)

        rootView.onToggleBoardOuterShadowSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardOuterShadowPresetSnapshot?.softenInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardOuterShadowPresetSnapshot, BoardOuterShadowPresetSnapshot())
        XCTAssertNil(assembly.lastBoardOuterShadowPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardOuterShadowPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardOuterShadowPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.board_outer_shadow_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_outer_shadow_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10372),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardOuterShadowPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardOuterShadowStyle(.off))
        XCTAssertFalse(assembly.setBoardOuterShadowLiftOnActiveMove(false))
        XCTAssertFalse(assembly.setBoardOuterShadowSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_outer_shadow_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardOuterShadowPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardOuterShadowPreset?()
        XCTAssertNil(assembly.lastBoardOuterShadowPresetError)
        XCTAssertEqual(assembly.boardOuterShadowPresetSnapshot, BoardOuterShadowPresetSnapshot())
    }
    #endif
}
