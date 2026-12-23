import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyMoveHintsTests: XCTestCase {
    func testAssemblyIsMoveHintVisibleAndToggleMoveHintsSyncWithScreenAndRootView() {
        let assembly = PuzzleGameAppAssembly(
            gameStore: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 103)
        )

        XCTAssertTrue(assembly.isMoveHintVisible)
        XCTAssertTrue(assembly.makeScreen().isMoveHintVisible)
        XCTAssertNotNil(assembly.makeScreen().makeRootView().onHint)

        assembly.toggleMoveHints()
        XCTAssertFalse(assembly.isMoveHintVisible)
        XCTAssertFalse(assembly.settingsViewModel.settings.showMoveHints)
        XCTAssertFalse(assembly.makeScreen().isMoveHintVisible)
        XCTAssertNil(assembly.makeScreen().makeRootView().onHint)

        assembly.settingsViewModel.send(.resetDefaults)
        XCTAssertTrue(assembly.isMoveHintVisible)
        XCTAssertTrue(assembly.makeScreen().isMoveHintVisible)
        XCTAssertNotNil(assembly.makeScreen().makeRootView().onHint)
    }

    func testFileBackedAssemblyToggleMoveHintsPersistsAcrossReload() {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("assembly-move-hints-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }

        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: directory,
            generator: SeededGenerator(seed: 107)
        )
        XCTAssertTrue(firstAssembly.isMoveHintVisible)
        firstAssembly.toggleMoveHints()
        XCTAssertFalse(firstAssembly.isMoveHintVisible)

        let reloadedAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: directory,
            generator: SeededGenerator(seed: 107)
        )
        XCTAssertFalse(reloadedAssembly.isMoveHintVisible)
        XCTAssertFalse(reloadedAssembly.makeScreen().isMoveHintVisible)
        XCTAssertNil(reloadedAssembly.makeScreen().makeRootView().onHint)
    }
}
#endif
