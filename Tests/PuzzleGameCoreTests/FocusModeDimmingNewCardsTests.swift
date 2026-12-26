import XCTest
@testable import PuzzleGameCore

final class FocusModeDimmingNewCardsTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testNewSecondaryCardsShareFocusModeSecondaryChromeOpacity() {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(size: 4)))

        let standardView = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            focusModeSnapshot: .forPreset(.standard),
            restReminderSnapshot: RestReminderSnapshot(isEnabled: true, interval: .thirtyMinutes),
            boardPresetFavoritesSnapshot: BoardPresetFavoritesSnapshot(
                presets: [BoardPresetFavorite(name: "Daily", boardSize: 4, focusPreset: .standard)]
            ),
            endlessScoreGoalSnapshot: EndlessScoreGoalSnapshot(target: .twentyFiveThousand, bestEndlessScore: 10_000)
        )
        XCTAssertEqual(standardView.secondaryChromeOpacity, 1.0, accuracy: 0.001)
        _ = standardView.body

        let zenView = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            focusModeSnapshot: .forPreset(.zen),
            restReminderSnapshot: RestReminderSnapshot(isEnabled: true, interval: .thirtyMinutes),
            boardPresetFavoritesSnapshot: BoardPresetFavoritesSnapshot(
                presets: [BoardPresetFavorite(name: "Zen 5x5", boardSize: 5, focusPreset: .zen)]
            ),
            endlessScoreGoalSnapshot: EndlessScoreGoalSnapshot(target: .fiftyThousand, bestEndlessScore: 15_000)
        )
        XCTAssertEqual(zenView.secondaryChromeOpacity, 0.8, accuracy: 0.001)
        _ = zenView.body

        let dimmedWithError = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            focusModeSnapshot: .forPreset(.competition),
            restReminderSnapshot: RestReminderSnapshot(isEnabled: true, interval: .fifteenMinutes),
            restReminderError: .corruptedData,
            boardPresetFavoritesSnapshot: BoardPresetFavoritesSnapshot(),
            boardPresetFavoritesError: .corruptedData,
            endlessScoreGoalSnapshot: EndlessScoreGoalSnapshot(),
            endlessScoreGoalError: .corruptedData
        )
        XCTAssertEqual(dimmedWithError.secondaryChromeOpacity, 0.8, accuracy: 0.001)
        XCTAssertEqual(dimmedWithError.activeStoreErrorCount, 3)
        _ = dimmedWithError.body
    }
    #endif
}
