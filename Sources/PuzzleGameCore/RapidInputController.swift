public enum InputSubmissionResult: Equatable, Sendable {
    case executed(MoveOutcome, transitions: [TileTransition])
    case queued(depth: Int)
    case droppedQueueFull
    case ignoredGameInactive
}

public struct RapidInputController: Equatable, Sendable {
    public private(set) var session: GameSession
    public private(set) var pendingDirections: [MoveDirection]
    public private(set) var isAnimating: Bool
    public let maxQueueCapacity: Int

    public init(session: GameSession, maxQueueCapacity: Int = 4) {
        precondition(maxQueueCapacity >= 1)
        self.session = session
        self.pendingDirections = []
        self.isAnimating = false
        self.maxQueueCapacity = maxQueueCapacity
    }

    public mutating func submit(_ direction: MoveDirection, generator: inout SeededGenerator) -> InputSubmissionResult {
        guard session.board.status == .playing else {
            clearQueue()
            return .ignoredGameInactive
        }

        if isAnimating {
            guard pendingDirections.count < maxQueueCapacity else {
                return .droppedQueueFull
            }
            pendingDirections.append(direction)
            return .queued(depth: pendingDirections.count)
        }

        return execute(direction, generator: &generator)
    }

    public mutating func finishAnimationAndAdvance(generator: inout SeededGenerator) -> InputSubmissionResult? {
        isAnimating = false
        guard session.board.status == .playing else {
            pendingDirections.removeAll()
            return nil
        }

        while !pendingDirections.isEmpty {
            let nextDirection = pendingDirections.removeFirst()
            let result = execute(nextDirection, generator: &generator)
            if case .executed(let outcome, _) = result, outcome.moved {
                return result
            }
            if session.board.status != .playing {
                pendingDirections.removeAll()
                return result
            }
        }

        return nil
    }

    public mutating func flushAll(generator: inout SeededGenerator) -> [InputSubmissionResult] {
        var results: [InputSubmissionResult] = []
        while let result = finishAnimationAndAdvance(generator: &generator) {
            results.append(result)
            isAnimating = false
        }
        return results
    }

    @discardableResult
    public mutating func continuePlayingEndless() -> Bool {
        guard session.continuePlayingEndless() else {
            return false
        }
        clearQueue()
        return true
    }

    public mutating func undo() -> Bool {
        clearQueue()
        return session.undo()
    }

    public mutating func reset(generator: inout SeededGenerator) {
        clearQueue()
        session.reset(generator: &generator)
    }

    public mutating func changeBoardSize(_ newSize: BoardSizeOption, generator: inout SeededGenerator) {
        clearQueue()
        session.changeBoardSize(newSize, generator: &generator)
    }

    public mutating func clearQueue() {
        pendingDirections.removeAll()
        isAnimating = false
    }

    private mutating func execute(_ direction: MoveDirection, generator: inout SeededGenerator) -> InputSubmissionResult {
        var transitions = TileTransitionPlanner.planMove(cells: session.board.cells, direction: direction)
        let outcome = session.applyMove(direction, generator: &generator)

        if let spawnedPosition = outcome.spawnedPosition, let spawnedValue = outcome.spawnedValue {
            transitions.append(TileTransitionPlanner.planSpawn(at: spawnedPosition, value: spawnedValue))
        }

        if session.board.status != .playing {
            pendingDirections.removeAll()
            isAnimating = false
        } else {
            isAnimating = outcome.moved
        }

        return .executed(outcome, transitions: transitions)
    }
}
