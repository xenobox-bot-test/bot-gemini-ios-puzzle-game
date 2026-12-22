import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameScreenAccessibilityHintsEdgeCasesTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testDailyChallengeStartRetryAndResetToStandardUpdatesHints() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 31))
        let fixedDate = Date(timeIntervalSince1970: 1_766_361_600)
        let screen = assembly.makeScreen(dailyReferenceDate: fixedDate)

        XCTAssertEqual(
            screen.dailyChallengeButtonAccessibilityHint,
            "Switches to today's seeded daily puzzle"
        )

        screen.triggerDailyChallengeAction()
        XCTAssertTrue(assembly.gameViewModel.isDailyChallengeActive)
        XCTAssertEqual(
            screen.dailyChallengeButtonAccessibilityHint,
            "Restarts today's daily puzzle with the same seed"
        )
        XCTAssertTrue(screen.screenAccessibilitySummary.hasPrefix("Daily,"))

        screen.triggerDailyChallengeAction()
        XCTAssertTrue(assembly.gameViewModel.isDailyChallengeActive)
        XCTAssertEqual(
            screen.dailyChallengeButtonAccessibilityHint,
            "Restarts today's daily puzzle with the same seed"
        )

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertFalse(assembly.gameViewModel.isDailyChallengeActive)
        XCTAssertEqual(
            screen.dailyChallengeButtonAccessibilityHint,
            "Switches to today's seeded daily puzzle"
        )
        XCTAssertTrue(screen.screenAccessibilitySummary.hasPrefix("Standard,"))
        _ = screen.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testRepeatedSettingsSheetTogglesKeepHintsIsolatedAndSynchronized() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 42))
        let fixedDate = Date(timeIntervalSince1970: 1_766_361_600)
        let screen = assembly.makeScreen(dailyReferenceDate: fixedDate)

        screen.triggerDailyChallengeAction()
        let expectedDailyHint = "Restarts today's daily puzzle with the same seed"
        let expectedGestureHint = "Swipe up, down, left, or right to slide tiles"

        for _ in 0..<2 {
            assembly.gameViewModel.toggleSettings()
            XCTAssertEqual(screen.settingsButtonAccessibilityLabel, "Close Settings")
            XCTAssertEqual(screen.settingsButtonAccessibilityHint, "Dismisses the settings sheet")
            XCTAssertEqual(screen.dailyChallengeButtonAccessibilityHint, expectedDailyHint)
            XCTAssertEqual(screen.boardGestureAccessibilityHint, expectedGestureHint)

            assembly.gameViewModel.toggleSettings()
            XCTAssertEqual(screen.settingsButtonAccessibilityLabel, "Open Settings")
            XCTAssertEqual(
                screen.settingsButtonAccessibilityHint,
                "Opens sound, haptics, theme, and daily stats settings"
            )
            XCTAssertEqual(screen.dailyChallengeButtonAccessibilityHint, expectedDailyHint)
            XCTAssertEqual(screen.boardGestureAccessibilityHint, expectedGestureHint)
        }
        _ = screen.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testDragGesturePreservesBoardAccessibilityHintAndRefreshesSummary() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 55))
        let fixedDate = Date(timeIntervalSince1970: 1_766_361_600)
        let screen = assembly.makeScreen(dailyReferenceDate: fixedDate)

        let beforeDrag = screen.boardGestureAccessibilityHint
        assembly.gameViewModel.handleDrag(dx: -80, dy: 4)
        assembly.gameViewModel.handleDrag(dx: 2, dy: 2)

        XCTAssertEqual(screen.boardGestureAccessibilityHint, beforeDrag)
        XCTAssertEqual(
            screen.boardGestureAccessibilityHint,
            "Swipe up, down, left, or right to slide tiles"
        )
        XCTAssertTrue(
            screen.screenAccessibilitySummary.contains(assembly.gameViewModel.rootState.headerAccessibilityLabel)
        )
        _ = screen.body
    }
    #endif
}
