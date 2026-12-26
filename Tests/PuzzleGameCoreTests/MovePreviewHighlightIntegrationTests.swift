import XCTest
@testable import PuzzleGameCore

final class MovePreviewHighlightIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testMovePreviewHighlightHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            movePreviewHighlightStore: InMemoryMovePreviewHighlightStore(),
            generator: SeededGenerator(seed: 10099)
        )
        XCTAssertEqual(assembly.movePreviewHighlightSnapshot, MovePreviewHighlightSnapshot())

        XCTAssertTrue(assembly.selectMovePreviewIntensity(.bright))
        XCTAssertEqual(assembly.movePreviewHighlightSnapshot?.intensity, .bright)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.movePreviewHighlightSnapshot)
        XCTAssertNil(rootView.movePreviewHighlightError)
        _ = rootView.body

        rootView.onSelectMovePreviewIntensity?(.off)
        XCTAssertEqual(assembly.movePreviewHighlightSnapshot?.intensity, .off)

        rootView.onToggleMovePreviewMergeTargets?()
        XCTAssertFalse(assembly.movePreviewHighlightSnapshot?.highlightMergeTargets ?? true)

        rootView.onToggleMovePreviewEmptyDestinations?()
        XCTAssertTrue(assembly.movePreviewHighlightSnapshot?.highlightEmptyDestinations ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.movePreviewHighlightSnapshot, MovePreviewHighlightSnapshot())
        XCTAssertNil(assembly.lastMovePreviewHighlightError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("MovePreviewHighlightIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "MovePreviewHighlightIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-move-preview-highlight".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.move_preview_highlight.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10100),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastMovePreviewHighlightError, .corruptedData)

        XCTAssertFalse(assembly.selectMovePreviewIntensity(.bright))
        XCTAssertFalse(assembly.setMovePreviewHighlightMergeTargets(false))
        XCTAssertFalse(assembly.setMovePreviewHighlightEmptyDestinations(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.move_preview_highlight.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.movePreviewHighlightError, .corruptedData)
        _ = rootView.body

        rootView.onResetMovePreviewHighlight?()
        XCTAssertNil(assembly.lastMovePreviewHighlightError)
        XCTAssertEqual(assembly.movePreviewHighlightSnapshot, MovePreviewHighlightSnapshot())
    }
    #endif
}
