import XCTest
@testable import PuzzleGameCore

final class FocusModeDimmingHistoryAndHintsTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testHistorySummaryAndHintControlsRespectFocusModeOpacity() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 9201))
        assembly.settingsViewModel.toggleMoveHints()

        XCTAssertTrue(assembly.selectFocusModePreset(.standard))
        let standardView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(standardView.secondaryChromeOpacity, 1.0, accuracy: 0.001)
        XCTAssertNotNil(standardView.recentGames)
        _ = standardView.body

        XCTAssertTrue(assembly.selectFocusModePreset(.zen))
        let zenView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(zenView.secondaryChromeOpacity, 0.8, accuracy: 0.001)
        XCTAssertTrue(zenView.shouldHideScoreInFocusMode)
        XCTAssertTrue(zenView.shouldHideTimerInFocusMode)
        _ = zenView.body

        XCTAssertTrue(assembly.selectFocusModePreset(.competition))
        let competitionView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(competitionView.secondaryChromeOpacity, 0.8, accuracy: 0.001)
        XCTAssertFalse(competitionView.shouldHideScoreInFocusMode)
        _ = competitionView.body
    }
    #endif
}
