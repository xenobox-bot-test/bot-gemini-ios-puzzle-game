import XCTest
@testable import PuzzleGameCore

final class BoardRotationHintIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardRotationHintHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            boardRotationHintStore: InMemoryBoardRotationHintStore(),
            generator: SeededGenerator(seed: 10001)
        )
        XCTAssertEqual(assembly.boardRotationHintSnapshot, BoardRotationHintSnapshot())

        XCTAssertTrue(assembly.showBoardRotationHint(direction: .counterClockwise))
        XCTAssertTrue(assembly.boardRotationHintSnapshot?.isHintVisible ?? false)
        XCTAssertEqual(assembly.boardRotationHintSnapshot?.preferredDirection, .counterClockwise)
        XCTAssertEqual(assembly.boardRotationHintSnapshot?.totalHintsShown, 1)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.boardRotationHintSnapshot)
        XCTAssertNil(rootView.boardRotationHintError)
        _ = rootView.body

        rootView.onDismissBoardRotationHint?()
        XCTAssertFalse(assembly.boardRotationHintSnapshot?.isHintVisible ?? true)

        rootView.onSelectBoardRotationHintDirection?(.clockwise)
        XCTAssertEqual(assembly.boardRotationHintSnapshot?.preferredDirection, .clockwise)

        rootView.onToggleBoardRotationHintEnabled?()
        XCTAssertFalse(assembly.boardRotationHintSnapshot?.isEnabled ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.boardRotationHintSnapshot, BoardRotationHintSnapshot())
        XCTAssertNil(assembly.lastBoardRotationHintError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoardRotationHintIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "BoardRotationHintIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-board-rotation-hint".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.board_rotation_hint.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10002),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastBoardRotationHintError, .corruptedData)

        XCTAssertFalse(assembly.setBoardRotationHintEnabled(false))
        XCTAssertFalse(assembly.showBoardRotationHint())
        XCTAssertFalse(assembly.dismissBoardRotationHint())
        XCTAssertFalse(assembly.selectBoardRotationHintDirection(.counterClockwise))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.board_rotation_hint.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.boardRotationHintError, .corruptedData)
        _ = rootView.body

        rootView.onResetBoardRotationHint?()
        XCTAssertNil(assembly.lastBoardRotationHintError)
        XCTAssertEqual(assembly.boardRotationHintSnapshot, BoardRotationHintSnapshot())
    }
    #endif
}
