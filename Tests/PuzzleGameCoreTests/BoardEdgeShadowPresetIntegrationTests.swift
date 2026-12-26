import XCTest
@testable import PuzzleGameCore

final class BoardEdgeShadowPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardEdgeShadowPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardEdgeShadowPresetStore: InMemoryBoardEdgeShadowPresetStore(),
            generator: SeededGenerator(seed: 10491)
        )
        XCTAssertEqual(assembly.boardEdgeShadowPresetSnapshot, BoardEdgeShadowPresetSnapshot())

        XCTAssertTrue(assembly.selectBoardEdgeShadowStyle(.medium))
        XCTAssertEqual(assembly.boardEdgeShadowPresetSnapshot?.style, .medium)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardEdgeShadowPresetSnapshot)
        XCTAssertNil(rootView.boardEdgeShadowPresetError)
        _ = rootView.body

        rootView.onSelectBoardEdgeShadowStyle?(.deep)
        XCTAssertEqual(assembly.boardEdgeShadowPresetSnapshot?.style, .deep)

        rootView.onToggleBoardEdgeShadowExpandOnMove?()
        XCTAssertFalse(assembly.boardEdgeShadowPresetSnapshot?.expandOnMove ?? true)

        rootView.onToggleBoardEdgeShadowSoftenInDarkMode?()
        XCTAssertFalse(assembly.boardEdgeShadowPresetSnapshot?.softenInDarkMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardEdgeShadowPresetSnapshot, BoardEdgeShadowPresetSnapshot())
        XCTAssertNil(assembly.lastBoardEdgeShadowPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardEdgeShadowPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardEdgeShadowPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-puzzle_game.board_edge_shadow_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_edge_shadow_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10492),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardEdgeShadowPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectBoardEdgeShadowStyle(.off))
        XCTAssertFalse(assembly.setBoardEdgeShadowExpandOnMove(false))
        XCTAssertFalse(assembly.setBoardEdgeShadowSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_edge_shadow_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardEdgeShadowPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardEdgeShadowPreset?()
        XCTAssertNil(assembly.lastBoardEdgeShadowPresetError)
        XCTAssertEqual(assembly.boardEdgeShadowPresetSnapshot, BoardEdgeShadowPresetSnapshot())
    }
    #endif
}
