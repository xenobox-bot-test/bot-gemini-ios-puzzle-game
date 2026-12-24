public struct PuzzleRootState: Equatable, Sendable {
    public let currentScore: Int
    public let bestScore: Int
    public let canUndo: Bool
    public let selectedSize: BoardSizeOption
    public let board: GameBoard
    public let overlayState: GameOverlayState
    public let statusAnnouncement: String
    public let headerAccessibilityLabel: String
    public let boardAccessibilityLabel: String
    public let comboSnapshot: MergeComboSnapshot

    public init(
        currentScore: Int,
        bestScore: Int,
        canUndo: Bool,
        selectedSize: BoardSizeOption,
        board: GameBoard,
        overlayState: GameOverlayState,
        statusAnnouncement: String,
        headerAccessibilityLabel: String,
        boardAccessibilityLabel: String,
        comboSnapshot: MergeComboSnapshot = MergeComboSnapshot()
    ) {
        self.currentScore = currentScore
        self.bestScore = bestScore
        self.canUndo = canUndo
        self.selectedSize = selectedSize
        self.board = board
        self.overlayState = overlayState
        self.statusAnnouncement = statusAnnouncement
        self.headerAccessibilityLabel = headerAccessibilityLabel
        self.boardAccessibilityLabel = boardAccessibilityLabel
        self.comboSnapshot = comboSnapshot
    }

    public var boardSummary: GameBoardSummary {
        GameBoardSummary.from(board: board)
    }

    public var isBoardEmpty: Bool {
        boardSummary.isEmpty
    }

    public var isBoardFull: Bool {
        boardSummary.isFull
    }

    public var boardFillRatio: Double {
        boardSummary.fillRatio
    }

    public var boardOccupiedCells: Int {
        boardSummary.occupiedCells
    }

    public var boardEmptyCells: Int {
        boardSummary.emptyCells
    }

    public var boardTotalCells: Int {
        boardSummary.totalCells
    }

    public var boardHighestTile: Int {
        boardSummary.highestTile
    }

    public var boardHasMergeableMove: Bool {
        boardSummary.hasMergeableMove
    }

    public var boardFillPercentage: Int {
        boardSummary.fillPercentage
    }

    public var boardAccessibilityDescription: String {
        boardSummary.accessibilityDescription
    }

    public var boardSize: Int {
        boardSummary.size
    }

    public var boardScore: Int {
        boardSummary.score
    }

    public var boardStatus: GameStatus {
        boardSummary.status
    }

    public var isBoardPlaying: Bool {
        boardSummary.isPlaying
    }

    public var isBoardWon: Bool {
        boardSummary.isWon
    }

    public var isBoardLost: Bool {
        boardSummary.isLost
    }

    public var isBoardFinished: Bool {
        boardSummary.isFinished
    }

    public var isEndlessMode: Bool {
        board.isEndlessMode
    }

    public var canContinueEndless: Bool {
        board.canContinueEndless
    }

    public func resultSummary(dailyDateIdentifier: String? = nil) -> GameResultSummary {
        GameResultSummary.from(state: self, dailyDateIdentifier: dailyDateIdentifier)
    }

    public var suggestedMoveDirection: MoveDirection? {
        board.bestMoveDirection()
    }

    public func mergeScore(for direction: MoveDirection) -> Int {
        board.mergeScore(for: direction)
    }

    public var suggestedMoveMergeScore: Int {
        guard let direction = suggestedMoveDirection else {
            return 0
        }
        return mergeScore(for: direction)
    }

    public var hasMergeableSuggestedMove: Bool {
        suggestedMoveMergeScore > 0
    }

    public var moveHintAccessibilityLabel: String {
        guard let direction = suggestedMoveDirection else {
            return "No move available"
        }
        let score = mergeScore(for: direction)
        if score > 0 {
            return "Suggested move \(direction.rawValue), +\(score) merge score"
        }
        return "Suggested move \(direction.rawValue), slide only"
    }

    public static func from(
        session: GameSession,
        comboSnapshot: MergeComboSnapshot = MergeComboSnapshot()
    ) -> PuzzleRootState {
        let board = session.board
        let overlay = GameOverlayState.from(board: board)
        let announcement = makeStatusAnnouncement(board: board, overlay: overlay)
        let headerLabel = "Score \(session.currentScore), Best \(session.bestScore), Board \(session.selectedSize.label)"
        let boardLabel = "\(session.selectedSize.label) puzzle board, highest tile \(board.highestTile())"

        return PuzzleRootState(
            currentScore: session.currentScore,
            bestScore: session.bestScore,
            canUndo: session.canUndo,
            selectedSize: session.selectedSize,
            board: board,
            overlayState: overlay,
            statusAnnouncement: announcement,
            headerAccessibilityLabel: headerLabel,
            boardAccessibilityLabel: boardLabel,
            comboSnapshot: comboSnapshot
        )
    }

    public static func from(
        controller: RapidInputController,
        comboSnapshot: MergeComboSnapshot = MergeComboSnapshot()
    ) -> PuzzleRootState {
        from(session: controller.session, comboSnapshot: comboSnapshot)
    }

    private static func makeStatusAnnouncement(board: GameBoard, overlay: GameOverlayState) -> String {
        switch overlay {
        case .won(let finalScore):
            return "You won with score \(finalScore)"
        case .gameOver(let finalScore):
            return "Game over with score \(finalScore)"
        case .hidden:
            return "Score \(board.score), highest tile \(board.highestTile())"
        }
    }
}
