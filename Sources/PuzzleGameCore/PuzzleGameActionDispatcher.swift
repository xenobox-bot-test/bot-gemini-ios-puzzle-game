import Foundation

public enum PuzzleGameAction: Equatable, Sendable {
    case move(MoveDirection)
    case applySuggestedMove
    case swipe(SwipeVector)
    case finishAnimation
    case flushQueue
    case undo
    case continuePlayingEndless
    case startNewGame
    case startDailyChallenge(date: Date, size: BoardSizeOption?)
    case selectBoardSize(BoardSizeOption)
    case dismissBanner(GameStatusBannerKey)
}

public final class PuzzleGameActionDispatcher {
    public let coordinator: PuzzleGameCoordinator
    public private(set) var dismissedBannerKeys: Set<GameStatusBannerKey> = []

    public var currentRootState: PuzzleRootState {
        coordinator.currentRootState
    }

    public var isBoardEmpty: Bool {
        coordinator.isBoardEmpty
    }

    public var isBoardFull: Bool {
        coordinator.isBoardFull
    }

    public var boardFillRatio: Double {
        coordinator.boardFillRatio
    }

    public var boardOccupiedCells: Int {
        coordinator.boardOccupiedCells
    }

    public var boardEmptyCells: Int {
        coordinator.boardEmptyCells
    }

    public var boardTotalCells: Int {
        coordinator.boardTotalCells
    }

    public var boardHighestTile: Int {
        coordinator.boardHighestTile
    }

    public var boardHasMergeableMove: Bool {
        coordinator.boardHasMergeableMove
    }

    public var boardFillPercentage: Int {
        coordinator.boardFillPercentage
    }

    public var boardAccessibilityDescription: String {
        coordinator.boardAccessibilityDescription
    }

    public var boardSize: Int {
        coordinator.boardSize
    }

    public var boardScore: Int {
        coordinator.boardScore
    }

    public var boardStatus: GameStatus {
        coordinator.boardStatus
    }

    public var isBoardPlaying: Bool {
        coordinator.isBoardPlaying
    }

    public var isBoardWon: Bool {
        coordinator.isBoardWon
    }

    public var isBoardLost: Bool {
        coordinator.isBoardLost
    }

    public var suggestedMoveDirection: MoveDirection? {
        coordinator.suggestedMoveDirection
    }

    public func mergeScore(for direction: MoveDirection) -> Int {
        coordinator.mergeScore(for: direction)
    }

    public var suggestedMoveMergeScore: Int {
        coordinator.suggestedMoveMergeScore
    }

    public var hasMergeableSuggestedMove: Bool {
        coordinator.hasMergeableSuggestedMove
    }

    public var activeBanner: GameStatusBanner? {
        GameStatusBanner.resolve(from: coordinator, dismissedKeys: dismissedBannerKeys)
    }

    public init(coordinator: PuzzleGameCoordinator) {
        self.coordinator = coordinator
    }

    @discardableResult
    public func dispatch(_ action: PuzzleGameAction) -> PuzzleRootState {
        switch action {
        case .move(let direction):
            _ = coordinator.submit(direction)
            rearmSaveErrorIfRecovered()
        case .applySuggestedMove:
            if let direction = coordinator.suggestedMoveDirection {
                _ = coordinator.submit(direction)
                rearmSaveErrorIfRecovered()
            }
        case .swipe(let vector):
            _ = coordinator.submitSwipe(vector)
            rearmSaveErrorIfRecovered()
        case .finishAnimation:
            _ = coordinator.finishAnimationAndAdvance()
            rearmSaveErrorIfRecovered()
        case .flushQueue:
            _ = coordinator.flushAll()
            rearmSaveErrorIfRecovered()
        case .undo:
            _ = coordinator.undo()
            rearmSaveErrorIfRecovered()
        case .continuePlayingEndless:
            _ = coordinator.continuePlayingEndless()
            rearmSaveErrorIfRecovered()
        case .startNewGame:
            coordinator.startNewGame()
            dismissedBannerKeys.removeAll()
        case .startDailyChallenge(let date, let size):
            coordinator.startDailyChallenge(date: date, size: size)
            dismissedBannerKeys.remove(.dailyChallenge)
            rearmSaveErrorIfRecovered()
        case .selectBoardSize(let size):
            coordinator.changeBoardSize(size)
            dismissedBannerKeys.remove(.dailyChallenge)
            rearmSaveErrorIfRecovered()
        case .dismissBanner(let key):
            dismissedBannerKeys.insert(key)
        }
        return coordinator.currentRootState
    }

    private func rearmSaveErrorIfRecovered() {
        if coordinator.lastSaveError == nil {
            dismissedBannerKeys.remove(.saveError)
        }
    }
}
