public enum BoardDangerLevel: String, Equatable, Sendable {
    case safe
    case caution
    case critical
}

public struct GameBoardSummary: Equatable, Sendable {
    public let size: Int
    public let totalCells: Int
    public let occupiedCells: Int
    public let emptyCells: Int
    public let fillRatio: Double
    public let highestTile: Int
    public let score: Int
    public let status: GameStatus
    public let hasMergeableMove: Bool
    public let mergeablePairCount: Int

    public init(
        size: Int,
        totalCells: Int,
        occupiedCells: Int,
        emptyCells: Int,
        fillRatio: Double,
        highestTile: Int,
        score: Int,
        status: GameStatus,
        hasMergeableMove: Bool,
        mergeablePairCount: Int? = nil
    ) {
        self.size = size
        self.totalCells = totalCells
        self.occupiedCells = emptyCells >= 0 ? occupiedCells : 0
        self.emptyCells = max(0, emptyCells)
        self.fillRatio = fillRatio
        self.highestTile = highestTile
        self.score = score
        self.status = status
        self.hasMergeableMove = hasMergeableMove
        let fallbackPairs = hasMergeableMove ? 1 : 0
        self.mergeablePairCount = max(0, mergeablePairCount ?? fallbackPairs)
    }

    public var isEmpty: Bool {
        occupiedCells == 0
    }

    public var isFull: Bool {
        emptyCells == 0
    }

    public var isPlaying: Bool {
        status == .playing
    }

    public var isWon: Bool {
        status == .won
    }

    public var isLost: Bool {
        status == .lost
    }

    public var isFinished: Bool {
        isWon || isLost
    }

    public var fillPercentage: Int {
        let clamped = min(max(fillRatio, 0), 1)
        return Int((clamped * 100).rounded())
    }

    public var nextTargetTile: Int {
        var target = 2048
        while target <= highestTile && target < (Int.max / 2) {
            target *= 2
        }
        return target
    }

    public var progressToNextTarget: Double {
        let target = nextTargetTile
        guard target > 0, highestTile > 0 else {
            return 0
        }
        return min(1.0, max(0.0, Double(highestTile) / Double(target)))
    }

    public var mergeablePairsBadgeText: String {
        switch mergeablePairCount {
        case 0:
            return "No merges"
        case 1:
            return "1 merge"
        default:
            return "\(mergeablePairCount) merges"
        }
    }

    public var boardDangerLevel: BoardDangerLevel {
        if status == .lost || (emptyCells == 0 && !hasMergeableMove) {
            return .critical
        }
        if emptyCells <= 2 || (emptyCells <= 3 && !hasMergeableMove) {
            return .caution
        }
        return .safe
    }

    public var accessibilityDescription: String {
        let mergeText = hasMergeableMove ? "merge available" : "no merges available"
        return "\(size) by \(size) board, \(fillPercentage)% full, highest tile \(highestTile), score \(score), \(status.rawValue), \(mergeText)"
    }

    public static func from(board: GameBoard) -> GameBoardSummary {
        let size = board.size
        var occupied = 0
        var highest = 0
        var pairCount = 0

        for row in 0..<size {
            for column in 0..<size {
                let value = board.cells[row][column]
                if value > 0 {
                    occupied += 1
                    if value > highest {
                        highest = value
                    }
                    if column + 1 < size && board.cells[row][column + 1] == value {
                        pairCount += 1
                    }
                    if row + 1 < size && board.cells[row + 1][column] == value {
                        pairCount += 1
                    }
                }
            }
        }

        let total = size * size
        let empty = max(0, total - occupied)
        let ratio = total > 0 ? Double(occupied) / Double(total) : 0

        return GameBoardSummary(
            size: size,
            totalCells: total,
            occupiedCells: occupied,
            emptyCells: empty,
            fillRatio: ratio,
            highestTile: highest,
            score: board.score,
            status: board.status,
            hasMergeableMove: pairCount > 0,
            mergeablePairCount: pairCount
        )
    }
}
