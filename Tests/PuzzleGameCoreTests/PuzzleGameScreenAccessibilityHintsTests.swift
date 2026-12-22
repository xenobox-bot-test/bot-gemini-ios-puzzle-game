import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameScreenAccessibilityHintsTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testDefaultAccessibilityHintsOnPuzzleGameScreen() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 10))
        let fixedDate = Date(timeIntervalSince1970: 1_766_361_600)
        let screen = assembly.makeScreen(dailyReferenceDate: fixedDate)

        XCTAssertEqual(
            screen.dailyChallengeButtonAccessibilityHint,
            "Switches to today's seeded daily puzzle"
        )
        XCTAssertEqual(
            screen.settingsButtonAccessibilityHint,
            "Opens sound, haptics, theme, and daily stats settings"
        )
        XCTAssertEqual(
            screen.boardGestureAccessibilityHint,
            "Swipe up, down, left, or right to slide tiles"
        )
        _ = screen.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testAccessibilityHintsUpdateForDailyModeAndSettingsSheet() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 20))
        let fixedDate = Date(timeIntervalSince1970: 1_766_361_600)
        let screen = assembly.makeScreen(dailyReferenceDate: fixedDate)

        screen.triggerDailyChallengeAction()
        XCTAssertEqual(
            screen.dailyChallengeButtonAccessibilityHint,
            "Restarts today's daily puzzle with the same seed"
        )

        assembly.gameViewModel.toggleSettings()
        XCTAssertEqual(
            screen.settingsButtonAccessibilityHint,
            "Dismisses the settings sheet"
        )
        _ = screen.body

        assembly.gameViewModel.toggleSettings()
        XCTAssertEqual(
            screen.settingsButtonAccessibilityHint,
            "Opens sound, haptics, theme, and daily stats settings"
        )
    }
    #endif
}
