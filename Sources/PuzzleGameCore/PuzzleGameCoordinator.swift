import Foundation

public final class PuzzleGameCoordinator {
    private let store: GameStateStore
    private var generator: SeededGenerator
    private let swipeMapper: SwipeGestureMapper
    private let feedbackDispatcher: PuzzleFeedbackDispatcher?
    private let settingsProvider: () -> PuzzleSettings
    public let dailyStatsController: DailyChallengeStatsController?
    private let achievementStore: PlayerAchievementStore?
    private let statisticsStore: GameStatisticsStore?
    private var hasRecordedCurrentGameStatistics: Bool
    public private(set) var achievementTracker: PlayerAchievementTracker
    public private(set) var statisticsTracker: GameStatisticsTracker
    public private(set) var recentlyUnlockedAchievements: [PlayerAchievementID]
    public private(set) var controller: RapidInputController
    public private(set) var comboTracker: MergeComboTracker
    public private(set) var lastRestoreError: GamePersistenceError?
    public private(set) var lastSaveError: Error?
    public private(set) var activeDailyDateIdentifier: String?
    public private(set) var activeDailySeed: DailyChallengeSeed?
    public private(set) var lastFeedbackPlan: PuzzleFeedbackPlan?

    public var comboSnapshot: MergeComboSnapshot {
        comboTracker.snapshot()
    }

    public var achievementSnapshot: PlayerAchievementSnapshot {
        achievementTracker.snapshot
    }

    public var statisticsSnapshot: GameStatisticsSnapshot {
        statisticsTracker.snapshot
    }

    public var currentResultSummary: GameResultSummary {
        currentRootState.resultSummary(dailyDateIdentifier: activeDailyDateIdentifier)
    }

    public var currentRootState: PuzzleRootState {
        PuzzleRootState.from(controller: controller, comboSnapshot: comboSnapshot)
    }

    public var currentSession: GameSession {
        controller.session
    }

    public var currentBoardSummary: GameBoardSummary {
        currentRootState.boardSummary
    }

    public var isBoardEmpty: Bool {
        currentRootState.isBoardEmpty
    }

    public var isBoardFull: Bool {
        currentRootState.isBoardFull
    }

    public var boardFillRatio: Double {
        currentRootState.boardFillRatio
    }

    public var boardOccupiedCells: Int {
        currentRootState.boardOccupiedCells
    }

    public var boardEmptyCells: Int {
        currentRootState.boardEmptyCells
    }

    public var boardTotalCells: Int {
        currentRootState.boardTotalCells
    }

    public var boardHighestTile: Int {
        currentRootState.boardHighestTile
    }

    public var boardHasMergeableMove: Bool {
        currentRootState.boardHasMergeableMove
    }

    public var boardFillPercentage: Int {
        currentRootState.boardFillPercentage
    }

    public var boardAccessibilityDescription: String {
        currentRootState.boardAccessibilityDescription
    }

    public var boardSize: Int {
        currentRootState.boardSize
    }

    public var boardScore: Int {
        currentRootState.boardScore
    }

    public var boardStatus: GameStatus {
        currentRootState.boardStatus
    }

    public var isBoardPlaying: Bool {
        currentRootState.isBoardPlaying
    }

    public var isBoardWon: Bool {
        currentRootState.isBoardWon
    }

    public var isBoardLost: Bool {
        currentRootState.isBoardLost
    }

    public var suggestedMoveDirection: MoveDirection? {
        controller.session.board.bestMoveDirection()
    }

    public func mergeScore(for direction: MoveDirection) -> Int {
        controller.session.board.mergeScore(for: direction)
    }

    public var suggestedMoveMergeScore: Int {
        currentRootState.suggestedMoveMergeScore
    }

    public var hasMergeableSuggestedMove: Bool {
        currentRootState.hasMergeableSuggestedMove
    }

    public init(
        store: GameStateStore,
        defaultSize: BoardSizeOption = .fourByFour,
        maxQueueCapacity: Int = 4,
        swipeMapper: SwipeGestureMapper = SwipeGestureMapper(),
        generator: SeededGenerator,
        feedbackDispatcher: PuzzleFeedbackDispatcher? = nil,
        settingsProvider: @escaping () -> PuzzleSettings = { .defaultSettings },
        dailyStatsController: DailyChallengeStatsController? = nil,
        achievementStore: PlayerAchievementStore? = nil,
        comboMasterThreshold: Int = 5,
        statisticsStore: GameStatisticsStore? = nil
    ) {
        self.store = store
        self.swipeMapper = swipeMapper
        self.generator = generator
        self.feedbackDispatcher = feedbackDispatcher
        self.settingsProvider = settingsProvider
        self.dailyStatsController = dailyStatsController
        self.achievementStore = achievementStore
        self.statisticsStore = statisticsStore
        self.hasRecordedCurrentGameStatistics = false
        self.statisticsTracker = GameStatisticsTracker(
            snapshot: statisticsStore?.load() ?? GameStatisticsSnapshot()
        )
        self.achievementTracker = PlayerAchievementTracker(
            snapshot: achievementStore?.load() ?? PlayerAchievementSnapshot(),
            comboMasterThreshold: comboMasterThreshold
        )
        self.recentlyUnlockedAchievements = []

        var restoreError: GamePersistenceError?
        let initialSession: GameSession
        let initialComboSnapshot: MergeComboSnapshot
        do {
            if let restored = try store.loadPersistedState() {
                initialSession = try restored.makeSession()
                initialComboSnapshot = restored.comboSnapshot ?? MergeComboSnapshot()
            } else {
                initialSession = GameSession(size: defaultSize, generator: &self.generator)
                initialComboSnapshot = MergeComboSnapshot()
            }
        } catch let error as GamePersistenceError {
            restoreError = error
            initialSession = GameSession(size: defaultSize, generator: &self.generator)
            initialComboSnapshot = MergeComboSnapshot()
        } catch {
            restoreError = .corruptedData
            initialSession = GameSession(size: defaultSize, generator: &self.generator)
            initialComboSnapshot = MergeComboSnapshot()
        }

        self.lastRestoreError = restoreError
        self.lastSaveError = nil
        self.activeDailyDateIdentifier = nil
        self.activeDailySeed = nil
        self.lastFeedbackPlan = nil
        self.comboTracker = MergeComboTracker(snapshot: initialComboSnapshot)
        self.controller = RapidInputController(session: initialSession, maxQueueCapacity: maxQueueCapacity)
        recordGameStatisticsIfFinished()
        evaluateAchievements()
    }

    @discardableResult
    public func submit(_ direction: MoveDirection) -> InputSubmissionResult {
        let result = controller.submit(direction, generator: &generator)
        if case .executed(let outcome, _) = result {
            if outcome.moved {
                comboTracker.record(outcome: outcome)
                persistCurrentSession()
                recordDailyCompletionIfFinished()
                recordGameStatisticsIfFinished()
                evaluateAchievements()
            }
            emitFeedback(for: outcome)
        }
        return result
    }

    @discardableResult
    public func submitSwipe(_ vector: SwipeVector) -> InputSubmissionResult? {
        guard let direction = swipeMapper.direction(for: vector) else {
            return nil
        }
        return submit(direction)
    }

    @discardableResult
    public func finishAnimationAndAdvance() -> InputSubmissionResult? {
        let result = controller.finishAnimationAndAdvance(generator: &generator)
        if case .executed(let outcome, _) = result {
            if outcome.moved {
                comboTracker.record(outcome: outcome)
                persistCurrentSession()
                recordDailyCompletionIfFinished()
                recordGameStatisticsIfFinished()
                evaluateAchievements()
            }
            emitFeedback(for: outcome)
        }
        return result
    }

    @discardableResult
    public func flushAll() -> [InputSubmissionResult] {
        let results = controller.flushAll(generator: &generator)
        if !results.isEmpty {
            for result in results {
                if case .executed(let outcome, _) = result {
                    if outcome.moved {
                        comboTracker.record(outcome: outcome)
                    }
                    emitFeedback(for: outcome)
                }
            }
            persistCurrentSession()
            recordDailyCompletionIfFinished()
            recordGameStatisticsIfFinished()
            evaluateAchievements()
        }
        return results
    }

    public var canContinueEndless: Bool {
        controller.session.canContinueEndless
    }

    @discardableResult
    public func continuePlayingEndless() -> Bool {
        let didContinue = controller.continuePlayingEndless()
        if didContinue {
            persistCurrentSession()
            evaluateAchievements()
        }
        return didContinue
    }

    public func undo() -> Bool {
        let didUndo = controller.undo()
        if didUndo {
            comboTracker.undo()
            persistCurrentSession()
            emitFeedback(.undo)
        }
        return didUndo
    }

    public func startNewGame() {
        activeDailyDateIdentifier = nil
        activeDailySeed = nil
        comboTracker.reset()
        clearRecentlyUnlockedAchievements()
        hasRecordedCurrentGameStatistics = false
        controller.reset(generator: &generator)
        persistCurrentSession()
        emitFeedback(.newGame)
    }

    public func changeBoardSize(_ newSize: BoardSizeOption) {
        activeDailyDateIdentifier = nil
        activeDailySeed = nil
        comboTracker.reset()
        clearRecentlyUnlockedAchievements()
        hasRecordedCurrentGameStatistics = false
        controller.changeBoardSize(newSize, generator: &generator)
        persistCurrentSession()
        emitFeedback(.newGame)
    }

    public func startDailyChallenge(date: Date, size: BoardSizeOption? = nil) {
        let dailySeed = DailyChallengeSeed(date: date)
        let targetSize = size ?? controller.session.selectedSize
        let preservedBest = controller.session.bestScore
        activeDailyDateIdentifier = dailySeed.dateIdentifier
        activeDailySeed = dailySeed
        generator = dailySeed.makeGenerator()
        let dailySession = GameSession.startingDailyChallenge(
            date: date,
            size: targetSize,
            targetValue: controller.session.board.targetValue,
            bestScore: preservedBest
        )
        comboTracker.reset()
        clearRecentlyUnlockedAchievements()
        hasRecordedCurrentGameStatistics = false
        controller = RapidInputController(session: dailySession, maxQueueCapacity: controller.maxQueueCapacity)
        persistCurrentSession()
        emitFeedback(.newGame)
    }

    private func recordDailyCompletionIfFinished() {
        guard let activeDailySeed, let dailyStatsController else {
            return
        }
        let board = controller.session.board
        let isFinished = board.highestTile() >= board.targetValue || !board.canMove()
        guard isFinished else {
            return
        }
        dailyStatsController.recordCompletion(
            for: activeDailySeed,
            score: controller.session.currentScore,
            highestTile: board.highestTile()
        )
    }

    private func emitFeedback(for outcome: MoveOutcome) {
        guard outcome.moved else {
            emitFeedback(.invalidMove)
            return
        }
        if !controller.session.board.canMove() {
            emitFeedback(.gameOver)
        } else if outcome.mergedCount > 0 {
            emitFeedback(.merge(highestValue: controller.session.board.highestTile()))
        } else {
            emitFeedback(.move)
        }
    }

    private func emitFeedback(_ event: PuzzleFeedbackEvent) {
        guard let feedbackDispatcher else {
            return
        }
        lastFeedbackPlan = feedbackDispatcher.dispatch(event, settings: settingsProvider())
    }

    public func clearRecentlyUnlockedAchievements() {
        recentlyUnlockedAchievements = []
    }

    public func resetAchievements() {
        achievementTracker.reset()
        recentlyUnlockedAchievements = []
        try? achievementStore?.save(achievementTracker.snapshot)
    }

    public func resetGameStatistics() {
        statisticsTracker.reset()
        try? statisticsStore?.save(statisticsTracker.snapshot)
    }

    private func recordGameStatisticsIfFinished() {
        guard !hasRecordedCurrentGameStatistics else {
            return
        }
        let board = controller.session.board
        let didWin = board.highestTile() >= board.targetValue
        let isFinished = board.isEndlessMode ? !board.canMove() : (didWin || !board.canMove())
        guard isFinished else {
            return
        }
        hasRecordedCurrentGameStatistics = true
        let input = GameStatisticsRecordInput(
            score: controller.session.currentScore,
            highestTile: board.highestTile(),
            bestCombo: comboTracker.snapshot().bestCombo,
            didWin: didWin,
            isDailyChallenge: activeDailySeed != nil,
            boardSize: board.size,
            isEndlessMode: board.isEndlessMode
        )
        statisticsTracker.recordGame(input)
        try? statisticsStore?.save(statisticsTracker.snapshot)
    }

    private func evaluateAchievements() {
        let board = controller.session.board
        let isDailyFinished = activeDailySeed != nil && (board.highestTile() >= board.targetValue || !board.canMove())
        let input = PlayerAchievementEvaluationInput(
            highestTile: board.highestTile(),
            isEndlessMode: board.isEndlessMode,
            bestCombo: comboTracker.snapshot().bestCombo,
            completedDailyChallenge: isDailyFinished
        )
        let unlocked = achievementTracker.evaluate(input)
        if !unlocked.isEmpty {
            recentlyUnlockedAchievements.append(contentsOf: unlocked)
            try? achievementStore?.save(achievementTracker.snapshot)
        }
    }

    private func persistCurrentSession() {
        do {
            try store.save(controller.session, comboSnapshot: comboTracker.snapshot())
            lastSaveError = nil
        } catch {
            lastSaveError = error
        }
    }
}
