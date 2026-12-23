import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneMoveHintVisibilityTests: XCTestCase {
    func testAppAndSceneIsMoveHintVisibleTracksSettingsAndGatesRootViewOnHint() {
        let assembly = PuzzleGameAppAssembly(
            gameStore: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 61)
        )
        let scene = PuzzleGameAppScene(assembly: assembly)
        let app = PuzzleGameApp(assembly: assembly)

        XCTAssertTrue(scene.isMoveHintVisible)
        XCTAssertTrue(app.isMoveHintVisible)
        XCTAssertNotNil(scene.makeRootScreen().makeRootView().onHint)
        XCTAssertNotNil(app.makeScene().makeRootScreen().makeRootView().onHint)

        assembly.settingsViewModel.toggleMoveHints()
        XCTAssertFalse(scene.isMoveHintVisible)
        XCTAssertFalse(app.isMoveHintVisible)
        XCTAssertNil(scene.makeRootScreen().makeRootView().onHint)
        XCTAssertNil(app.makeScene().makeRootScreen().makeRootView().onHint)

        assembly.settingsViewModel.send(.resetDefaults)
        XCTAssertTrue(scene.isMoveHintVisible)
        XCTAssertTrue(app.isMoveHintVisible)
        XCTAssertNotNil(scene.makeRootScreen().makeRootView().onHint)
        XCTAssertNotNil(app.makeScene().makeRootScreen().makeRootView().onHint)
    }

    func testAppAndSceneToggleMoveHintsTwiceRestoresVisibility() {
        let assembly = PuzzleGameAppAssembly(
            gameStore: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 67)
        )
        let scene = PuzzleGameAppScene(assembly: assembly)
        let app = PuzzleGameApp(assembly: assembly)

        assembly.settingsViewModel.toggleMoveHints()
        XCTAssertFalse(scene.isMoveHintVisible)
        XCTAssertFalse(app.isMoveHintVisible)

        assembly.settingsViewModel.toggleMoveHints()
        XCTAssertTrue(scene.isMoveHintVisible)
        XCTAssertTrue(app.isMoveHintVisible)
    }
}
#endif
