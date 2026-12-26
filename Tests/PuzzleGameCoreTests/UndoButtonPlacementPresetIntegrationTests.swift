import XCTest
@testable import PuzzleGameCore

final class UndoButtonPlacementPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testUndoButtonPlacementPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            undoButtonPlacementPresetStore: InMemoryUndoButtonPlacementPresetStore(),
            generator: SeededGenerator(seed: 10155)
        )
        XCTAssertEqual(assembly.undoButtonPlacementPresetSnapshot, UndoButtonPlacementPresetSnapshot())

        XCTAssertTrue(assembly.selectUndoButtonPlacement(.bottomLeading))
        XCTAssertEqual(assembly.undoButtonPlacementPresetSnapshot?.placement, .bottomLeading)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.undoButtonPlacementPresetSnapshot)
        XCTAssertNil(rootView.undoButtonPlacementPresetError)
        _ = rootView.body

        rootView.onSelectUndoButtonPlacement?(.bottomTrailing)
        XCTAssertEqual(assembly.undoButtonPlacementPresetSnapshot?.placement, .bottomTrailing)

        rootView.onToggleUndoButtonShowRemainingCountBadge?()
        XCTAssertFalse(assembly.undoButtonPlacementPresetSnapshot?.showRemainingCountBadge ?? true)

        rootView.onToggleUndoButtonConfirmInBottomBar?()
        XCTAssertTrue(assembly.undoButtonPlacementPresetSnapshot?.confirmInBottomBar ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.undoButtonPlacementPresetSnapshot, UndoButtonPlacementPresetSnapshot())
        XCTAssertNil(assembly.lastUndoButtonPlacementPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("UndoButtonPlacementPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "UndoButtonPlacementPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-undo-button-placement-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.undo_button_placement_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10156),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastUndoButtonPlacementPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectUndoButtonPlacement(.hidden))
        XCTAssertFalse(assembly.setUndoButtonShowRemainingCountBadge(false))
        XCTAssertFalse(assembly.setUndoButtonConfirmInBottomBar(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.undo_button_placement_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.undoButtonPlacementPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetUndoButtonPlacementPreset?()
        XCTAssertNil(assembly.lastUndoButtonPlacementPresetError)
        XCTAssertEqual(assembly.undoButtonPlacementPresetSnapshot, UndoButtonPlacementPresetSnapshot())
    }
    #endif
}
