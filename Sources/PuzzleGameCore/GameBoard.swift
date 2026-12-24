public struct BoardPosition: Hashable, Equatable, Sendable, Codable {
    public let row: Int
    public let column: Int

    public init(row: Int, column: Int) {
        self.row = row
        self.column = column
    }
}

public enum GameStatus: String, Equatable, Sendable, Codable {
    case playing
    case won
    case lost
}

public struct MoveOutcome: Equatable, Sendable {
    public let moved: Bool
    public let scoreGained: Int
    public let mergedCount: Int
    public let spawnedPosition: BoardPosition?
    public let spawnedValue: Int?

    public init(
        moved: Bool,
        scoreGained: Int,
        mergedCount: Int,
        spawnedPosition: BoardPosition? = nil,
        spawnedValue: Int? = nil
    ) {
        self.moved = moved
        self.scoreGained = scoreGained
        self.mergedCount = mergedCount
        self.spawnedPosition = spawnedPosition
        self.spawnedValue = spawnedValue
    }
}

public struct GameBoard: Equatable, Sendable, Codable {
    public let size: Int
    public let targetValue: Int
    public private(set) var cells: [[Int]]
    public private(set) var score: Int
    public private(set) var status: GameStatus
    public private(set) var isEndlessMode: Bool

    public init(cells: [[Int]], targetValue: Int = 2048, score: Int = 0, isEndlessMode: Bool = false) {
        precondition(cells.count >= 2)
        let dimension = cells.count
        precondition(cells.allSatisfy { $0.count == dimension })
        self.size = dimension
        self.targetValue = targetValue
        self.cells = cells
        self.score = score
        self.isEndlessMode = isEndlessMode
        self.status = Self.evaluateStatus(cells: cells, targetValue: targetValue, isEndlessMode: isEndlessMode)
    }

    public init(size: Int = 4, targetValue: Int = 2048) {
        precondition(size >= 2)
        let empty = Array(repeating: Array(repeating: 0, count: size), count: size)
        self.init(cells: empty, targetValue: targetValue, score: 0, isEndlessMode: false)
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let size = try container.decode(Int.self, forKey: .size)
        let targetValue = try container.decode(Int.self, forKey: .targetValue)
        let cells = try container.decode([[Int]].self, forKey: .cells)
        let score = try container.decode(Int.self, forKey: .score)
        let status = try container.decode(GameStatus.self, forKey: .status)
        let isEndlessMode = try container.decodeIfPresent(Bool.self, forKey: .isEndlessMode) ?? false
        self.size = size
        self.targetValue = targetValue
        self.cells = cells
        self.score = score
        self.status = status
        self.isEndlessMode = isEndlessMode
    }

    public var canContinueEndless: Bool {
        status == .won && !isEndlessMode && canMove()
    }

    @discardableResult
    public mutating func continuePlayingEndless() -> Bool {
        guard canContinueEndless else {
            return false
        }
        isEndlessMode = true
        status = Self.evaluateStatus(cells: cells, targetValue: targetValue, isEndlessMode: true)
        return true
    }

    public static func startingNewGame(
        size: Int = 4,
        targetValue: Int = 2048,
        generator: inout SeededGenerator
    ) -> GameBoard {
        var board = GameBoard(size: size, targetValue: targetValue)
        _ = board.spawnRandomTile(using: &generator)
        _ = board.spawnRandomTile(using: &generator)
        board.status = evaluateStatus(cells: board.cells, targetValue: targetValue)
        return board
    }

    public mutating func move(_ direction: MoveDirection, generator: inout SeededGenerator) -> MoveOutcome {
        let baseOutcome = moveWithoutSpawn(direction)
        guard baseOutcome.moved else {
            return baseOutcome
        }
        let spawned = spawnRandomTile(using: &generator)
        status = Self.evaluateStatus(cells: cells, targetValue: targetValue, isEndlessMode: isEndlessMode)
        return MoveOutcome(
            moved: true,
            scoreGained: baseOutcome.scoreGained,
            mergedCount: baseOutcome.mergedCount,
            spawnedPosition: spawned?.position,
            spawnedValue: spawned?.value
        )
    }

    public mutating func moveWithoutSpawn(_ direction: MoveDirection) -> MoveOutcome {
        var updated = cells
        var totalScoreGained = 0
        var totalMergedCount = 0

        for index in 0..<size {
            let line = extractLine(at: index, direction: direction)
            let result = Self.slideAndMerge(line)
            totalScoreGained += result.scoreGained
            totalMergedCount += result.mergedCount
            writeLine(result.line, at: index, direction: direction, into: &updated)
        }

        let didMove = updated != cells
        guard didMove else {
            return MoveOutcome(moved: false, scoreGained: 0, mergedCount: 0)
        }

        cells = updated
        score += totalScoreGained
        status = Self.evaluateStatus(cells: cells, targetValue: targetValue, isEndlessMode: isEndlessMode)
        return MoveOutcome(
            moved: true,
            scoreGained: totalScoreGained,
            mergedCount: totalMergedCount
        )
    }

    public func emptyPositions() -> [BoardPosition] {
        var positions: [BoardPosition] = []
        for row in 0..<size {
            for column in 0..<size where cells[row][column] == 0 {
                positions.append(BoardPosition(row: row, column: column))
            }
        }
        return positions
    }

    public func highestTile() -> Int {
        var best = 0
        for row in cells {
            for value in row where value > best {
                best = value
            }
        }
        return best
    }

    public func canMove() -> Bool {
        Self.hasAvailableMove(in: cells)
    }

    public func tileValueDistribution() -> [Int: Int] {
        var counts: [Int: Int] = [:]
        for row in cells {
            for value in row where value > 0 {
                counts[value, default: 0] += 1
            }
        }
        return counts
    }

    public func availableMoveDirections() -> [MoveDirection] {
        MoveDirection.allCases.filter { direction in
            var copy = self
            return copy.moveWithoutSpawn(direction).moved
        }
    }

    public func mergeScore(for direction: MoveDirection) -> Int {
        var copy = self
        return copy.moveWithoutSpawn(direction).scoreGained
    }

    public func bestMoveDirection() -> MoveDirection? {
        var bestDirection: MoveDirection?
        var bestScore = -1
        var bestMergedCount = -1

        for direction in MoveDirection.allCases {
            var copy = self
            let outcome = copy.moveWithoutSpawn(direction)
            guard outcome.moved else {
                continue
            }
            if outcome.scoreGained > bestScore || (outcome.scoreGained == bestScore && outcome.mergedCount > bestMergedCount) {
                bestDirection = direction
                bestScore = outcome.scoreGained
                bestMergedCount = outcome.mergedCount
            }
        }

        return bestDirection
    }

    private mutating func spawnRandomTile(using generator: inout SeededGenerator) -> (position: BoardPosition, value: Int)? {
        let empties = emptyPositions()
        guard !empties.isEmpty else {
            return nil
        }
        let chosenIndex = Int.random(in: 0..<empties.count, using: &generator)
        let valueRoll = Int.random(in: 0..<10, using: &generator)
        let value = valueRoll == 0 ? 4 : 2
        let position = empties[chosenIndex]
        cells[position.row][position.column] = value
        return (position, value)
    }

    private func extractLine(at index: Int, direction: MoveDirection) -> [Int] {
        switch direction {
        case .left:
            return cells[index]
        case .right:
            return cells[index].reversed()
        case .up:
            return (0..<size).map { cells[$0][index] }
        case .down:
            return (0..<size).reversed().map { cells[$0][index] }
        }
    }

    private func writeLine(_ line: [Int], at index: Int, direction: MoveDirection, into target: inout [[Int]]) {
        switch direction {
        case .left:
            target[index] = line
        case .right:
            target[index] = line.reversed()
        case .up:
            for row in 0..<size {
                target[row][index] = line[row]
            }
        case .down:
            for offset in 0..<size {
                target[size - 1 - offset][index] = line[offset]
            }
        }
    }

    private static func slideAndMerge(_ line: [Int]) -> (line: [Int], scoreGained: Int, mergedCount: Int) {
        let nonZero = line.filter { $0 != 0 }
        var merged: [Int] = []
        merged.reserveCapacity(line.count)
        var scoreGained = 0
        var mergedCount = 0
        var cursor = 0

        while cursor < nonZero.count {
            let current = nonZero[cursor]
            if cursor + 1 < nonZero.count && nonZero[cursor + 1] == current {
                let combined = current * 2
                merged.append(combined)
                scoreGained += combined
                mergedCount += 1
                cursor += 2
            } else {
                merged.append(current)
                cursor += 1
            }
        }

        while merged.count < line.count {
            merged.append(0)
        }

        return (merged, scoreGained, mergedCount)
    }

    private static func evaluateStatus(cells: [[Int]], targetValue: Int, isEndlessMode: Bool = false) -> GameStatus {
        if !isEndlessMode {
            for row in cells {
                if row.contains(where: { $0 >= targetValue }) {
                    return .won
                }
            }
        }
        return hasAvailableMove(in: cells) ? .playing : .lost
    }

    private static func hasAvailableMove(in cells: [[Int]]) -> Bool {
        let dimension = cells.count
        for row in 0..<dimension {
            for column in 0..<dimension {
                let value = cells[row][column]
                if value == 0 {
                    return true
                }
                if column + 1 < dimension && cells[row][column + 1] == value {
                    return true
                }
                if row + 1 < dimension && cells[row + 1][column] == value {
                    return true
                }
            }
        }
        return false
    }
}
