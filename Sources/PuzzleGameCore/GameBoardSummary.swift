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

    public init(
        size: Int,
        totalCells: Int,
        occupiedCells: Int,
        emptyCells: Int,
        fillRatio: Double,
        highestTile: Int,
        score: Int,
        status: GameStatus,
        hasMergeableMove: Bool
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

    public var accessibilityDescription: String {
        let mergeText = hasMergeableMove ? "merge available" : "no merges available"
        return "\(size) by \(size) board, \(fillPercentage)% full, highest tile \(highestTile), score \(score), \(status.rawValue), \(mergeText)"
    }

    public static func from(board: GameBoard) -> GameBoardSummary {
        let size = board.size
        var occupied = 0
        var highest = 0
        var mergeable = false

        for row in 0..<size {
            for column in 0..<size {
                let value = board.cells[row][column]
                if value > 0 {
                    occupied += 1
                    if value > highest {
                        highest = value
                    }
                    if column + 1 < size && board.cells[row][column + 1] == value {
                        mergeable = true
                    }
                    if row + 1 < size && board.cells[row + 1][column] == value {
                        mergeable = true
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
            hasMergeableMove: mergeable
        )
    }
}
