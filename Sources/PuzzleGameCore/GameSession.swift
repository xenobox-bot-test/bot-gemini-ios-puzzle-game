import Foundation

public enum BoardSizeOption: Int, CaseIterable, Identifiable, Codable, Sendable {
    case fourByFour = 4
    case fiveByFive = 5

    public var id: Int {
        rawValue
    }

    public var label: String {
        "\(rawValue)x\(rawValue)"
    }
}

public struct GameSessionSnapshot: Equatable, Codable, Sendable {
    public let board: GameBoard
    public let bestScore: Int

    public init(board: GameBoard, bestScore: Int) {
        self.board = board
        self.bestScore = bestScore
    }
}

public struct GameSession: Equatable, Sendable {
    public private(set) var board: GameBoard
    public private(set) var bestScore: Int
    public private(set) var previousSnapshot: GameSessionSnapshot?
    public private(set) var selectedSize: BoardSizeOption

    public var currentScore: Int {
        board.score
    }

    public var canUndo: Bool {
        previousSnapshot != nil
    }

    public init(
        size: BoardSizeOption = .fourByFour,
        targetValue: Int = 2048,
        bestScore: Int = 0,
        generator: inout SeededGenerator
    ) {
        let initialBoard = GameBoard.startingNewGame(
            size: size.rawValue,
            targetValue: targetValue,
            generator: &generator
        )
        self.board = initialBoard
        self.bestScore = max(bestScore, initialBoard.score)
        self.previousSnapshot = nil
        self.selectedSize = size
    }

    public init(board: GameBoard, bestScore: Int = 0) {
        self.board = board
        self.bestScore = max(bestScore, board.score)
        self.previousSnapshot = nil
        self.selectedSize = BoardSizeOption(rawValue: board.size) ?? .fourByFour
    }

    public static func restoring(
        board: GameBoard,
        bestScore: Int,
        previousSnapshot: GameSessionSnapshot?,
        selectedSize: BoardSizeOption
    ) -> GameSession {
        var session = GameSession(board: board, bestScore: bestScore)
        session.bestScore = bestScore
        session.previousSnapshot = previousSnapshot
        session.selectedSize = selectedSize
        return session
    }

    public static func startingDailyChallenge(
        date: Date,
        size: BoardSizeOption = .fourByFour,
        targetValue: Int = 2048,
        bestScore: Int = 0
    ) -> GameSession {
        var generator = DailyChallengeSeed(date: date).makeGenerator()
        return GameSession(
            size: size,
            targetValue: targetValue,
            bestScore: bestScore,
            generator: &generator
        )
    }

    public mutating func applyMove(_ direction: MoveDirection, generator: inout SeededGenerator) -> MoveOutcome {
        let candidateSnapshot = GameSessionSnapshot(board: board, bestScore: bestScore)
        let outcome = board.move(direction, generator: &generator)
        guard outcome.moved else {
            return outcome
        }
        previousSnapshot = candidateSnapshot
        bestScore = max(bestScore, board.score)
        return outcome
    }

    public mutating func applyMoveWithoutSpawn(_ direction: MoveDirection) -> MoveOutcome {
        let candidateSnapshot = GameSessionSnapshot(board: board, bestScore: bestScore)
        let outcome = board.moveWithoutSpawn(direction)
        guard outcome.moved else {
            return outcome
        }
        previousSnapshot = candidateSnapshot
        bestScore = max(bestScore, board.score)
        return outcome
    }

    @discardableResult
    public var canContinueEndless: Bool {
        board.canContinueEndless
    }

    @discardableResult
    public mutating func continuePlayingEndless() -> Bool {
        board.continuePlayingEndless()
    }

    public mutating func undo() -> Bool {
        guard let snapshot = previousSnapshot else {
            return false
        }
        board = snapshot.board
        bestScore = max(bestScore, snapshot.bestScore)
        previousSnapshot = nil
        return true
    }

    public mutating func reset(generator: inout SeededGenerator) {
        board = GameBoard.startingNewGame(
            size: selectedSize.rawValue,
            targetValue: board.targetValue,
            generator: &generator
        )
        previousSnapshot = nil
    }

    public mutating func changeBoardSize(_ newSize: BoardSizeOption, generator: inout SeededGenerator) {
        selectedSize = newSize
        reset(generator: &generator)
    }

    public mutating func resetBestScore() {
        bestScore = 0
    }
}
