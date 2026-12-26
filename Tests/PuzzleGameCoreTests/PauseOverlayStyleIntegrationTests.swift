import XCTest
@testable import PuzzleGameCore

final class PauseOverlayStyleIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testPauseOverlayStyleHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            pauseOverlayStyleStore: InMemoryPauseOverlayStyleStore(),
            generator: SeededGenerator(seed: 10111)
        )
        XCTAssertEqual(assembly.pauseOverlayStyleSnapshot, PauseOverlayStyleSnapshot())

        XCTAssertTrue(assembly.selectPauseOverlayBackdrop(.solid))
        XCTAssertEqual(assembly.pauseOverlayStyleSnapshot?.backdrop, .solid)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.pauseOverlayStyleSnapshot)
        XCTAssertNil(rootView.pauseOverlayStyleError)
        _ = rootView.body

        rootView.onSelectPauseOverlayBackdrop?(.dimmed)
        XCTAssertEqual(assembly.pauseOverlayStyleSnapshot?.backdrop, .dimmed)

        rootView.onTogglePauseOverlayHideBoardTiles?()
        XCTAssertFalse(assembly.pauseOverlayStyleSnapshot?.hideBoardTiles ?? true)

        rootView.onTogglePauseOverlayShowSessionSummary?()
        XCTAssertFalse(assembly.pauseOverlayStyleSnapshot?.showSessionSummary ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.pauseOverlayStyleSnapshot, PauseOverlayStyleSnapshot())
        XCTAssertNil(assembly.lastPauseOverlayStyleError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("PauseOverlayStyleIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "PauseOverlayStyleIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-pause-overlay-style".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.pause_overlay_style.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10112),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastPauseOverlayStyleError, .corruptedData)

        XCTAssertFalse(assembly.selectPauseOverlayBackdrop(.solid))
        XCTAssertFalse(assembly.setPauseOverlayHideBoardTiles(false))
        XCTAssertFalse(assembly.setPauseOverlayShowSessionSummary(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.pause_overlay_style.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.pauseOverlayStyleError, .corruptedData)
        _ = rootView.body

        rootView.onResetPauseOverlayStyle?()
        XCTAssertNil(assembly.lastPauseOverlayStyleError)
        XCTAssertEqual(assembly.pauseOverlayStyleSnapshot, PauseOverlayStyleSnapshot())
    }
    #endif
}
