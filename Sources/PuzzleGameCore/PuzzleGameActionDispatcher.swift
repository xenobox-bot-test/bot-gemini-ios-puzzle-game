import Foundation

public enum PuzzleGameAction: Equatable, Sendable {
    case move(MoveDirection)
    case swipe(SwipeVector)
    case finishAnimation
    case flushQueue
    case undo
    case startNewGame
    case startDailyChallenge(date: Date, size: BoardSizeOption?)
    case selectBoardSize(BoardSizeOption)
}

public final class PuzzleGameActionDispatcher {
    public let coordinator: PuzzleGameCoordinator

    public var currentRootState: PuzzleRootState {
        coordinator.currentRootState
    }

    public init(coordinator: PuzzleGameCoordinator) {
        self.coordinator = coordinator
    }

    @discardableResult
    public func dispatch(_ action: PuzzleGameAction) -> PuzzleRootState {
        switch action {
        case .move(let direction):
            _ = coordinator.submit(direction)
        case .swipe(let vector):
            _ = coordinator.submitSwipe(vector)
        case .finishAnimation:
            _ = coordinator.finishAnimationAndAdvance()
        case .flushQueue:
            _ = coordinator.flushAll()
        case .undo:
            _ = coordinator.undo()
        case .startNewGame:
            coordinator.startNewGame()
        case .startDailyChallenge(let date, let size):
            coordinator.startDailyChallenge(date: date, size: size)
        case .selectBoardSize(let size):
            coordinator.changeBoardSize(size)
        }
        return coordinator.currentRootState
    }
}
