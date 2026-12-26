import XCTest
@testable import PuzzleGameCore

final class UndoConfirmGuardIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testUndoConfirmGuardHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            undoConfirmGuardStore: InMemoryUndoConfirmGuardStore(),
            generator: SeededGenerator(seed: 10095)
        )
        XCTAssertEqual(assembly.undoConfirmGuardSnapshot, UndoConfirmGuardSnapshot())
        XCTAssertFalse(assembly.shouldConfirmUndo(currentScore: 500))
        XCTAssertTrue(assembly.shouldConfirmUndo(currentScore: 1000))

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.undoConfirmGuardSnapshot)
        XCTAssertNil(rootView.undoConfirmGuardError)
        _ = rootView.body

        rootView.onSelectUndoConfirmGuardThreshold?(500)
        XCTAssertEqual(assembly.undoConfirmGuardSnapshot?.minimumScoreThreshold, 500)
        XCTAssertTrue(assembly.shouldConfirmUndo(currentScore: 500))

        rootView.onToggleUndoConfirmGuardFirstUndo?()
        XCTAssertTrue(assembly.undoConfirmGuardSnapshot?.confirmEvenOnFirstUndo ?? false)
        XCTAssertTrue(assembly.shouldConfirmUndo(currentScore: 0, undoCountInGame: 0))

        rootView.onToggleUndoConfirmGuardEnabled?()
        XCTAssertFalse(assembly.undoConfirmGuardSnapshot?.isEnabled ?? true)
        XCTAssertFalse(assembly.shouldConfirmUndo(currentScore: 9999, undoCountInGame: 0))

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.undoConfirmGuardSnapshot, UndoConfirmGuardSnapshot())
        XCTAssertNil(assembly.lastUndoConfirmGuardError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("UndoConfirmGuardIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "UndoConfirmGuardIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-undo-confirm-guard".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.undo_confirm_guard.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10096),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastUndoConfirmGuardError, .corruptedData)

        XCTAssertFalse(assembly.setUndoConfirmGuardEnabled(false))
        XCTAssertFalse(assembly.selectUndoConfirmGuardThreshold(2000))
        XCTAssertFalse(assembly.setUndoConfirmGuardConfirmEvenOnFirstUndo(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.undo_confirm_guard.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.undoConfirmGuardError, .corruptedData)
        _ = rootView.body

        rootView.onResetUndoConfirmGuard?()
        XCTAssertNil(assembly.lastUndoConfirmGuardError)
        XCTAssertEqual(assembly.undoConfirmGuardSnapshot, UndoConfirmGuardSnapshot())
    }
    #endif
}
