import Foundation

public final class PuzzleGameCoordinator {
    private let store: GameStateStore
    private var generator: SeededGenerator
    private let swipeMapper: SwipeGestureMapper
    public private(set) var controller: RapidInputController
    public private(set) var lastRestoreError: GamePersistenceError?
    public private(set) var lastSaveError: Error?
    public private(set) var activeDailyDateIdentifier: String?

    public var currentRootState: PuzzleRootState {
        PuzzleRootState.from(controller: controller)
    }

    public var currentSession: GameSession {
        controller.session
    }

    public init(
        store: GameStateStore,
        defaultSize: BoardSizeOption = .fourByFour,
        maxQueueCapacity: Int = 4,
        swipeMapper: SwipeGestureMapper = SwipeGestureMapper(),
        generator: SeededGenerator
    ) {
        self.store = store
        self.swipeMapper = swipeMapper
        self.generator = generator

        var restoreError: GamePersistenceError?
        let initialSession: GameSession
        do {
            if let restored = try store.load() {
                initialSession = restored
            } else {
                initialSession = GameSession(size: defaultSize, generator: &self.generator)
            }
        } catch let error as GamePersistenceError {
            restoreError = error
            initialSession = GameSession(size: defaultSize, generator: &self.generator)
        } catch {
            restoreError = .corruptedData
            initialSession = GameSession(size: defaultSize, generator: &self.generator)
        }

        self.lastRestoreError = restoreError
        self.lastSaveError = nil
        self.activeDailyDateIdentifier = nil
        self.controller = RapidInputController(session: initialSession, maxQueueCapacity: maxQueueCapacity)
    }

    @discardableResult
    public func submit(_ direction: MoveDirection) -> InputSubmissionResult {
        let result = controller.submit(direction, generator: &generator)
        if case .executed(let outcome, _) = result, outcome.moved {
            persistCurrentSession()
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
        if case .executed(let outcome, _) = result, outcome.moved {
            persistCurrentSession()
        }
        return result
    }

    @discardableResult
    public func flushAll() -> [InputSubmissionResult] {
        let results = controller.flushAll(generator: &generator)
        if !results.isEmpty {
            persistCurrentSession()
        }
        return results
    }

    @discardableResult
    public func undo() -> Bool {
        let didUndo = controller.undo()
        if didUndo {
            persistCurrentSession()
        }
        return didUndo
    }

    public func startNewGame() {
        activeDailyDateIdentifier = nil
        controller.reset(generator: &generator)
        persistCurrentSession()
    }

    public func changeBoardSize(_ newSize: BoardSizeOption) {
        activeDailyDateIdentifier = nil
        controller.changeBoardSize(newSize, generator: &generator)
        persistCurrentSession()
    }

    public func startDailyChallenge(date: Date, size: BoardSizeOption? = nil) {
        let dailySeed = DailyChallengeSeed(date: date)
        let targetSize = size ?? controller.session.selectedSize
        let preservedBest = controller.session.bestScore
        activeDailyDateIdentifier = dailySeed.dateIdentifier
        generator = dailySeed.makeGenerator()
        let dailySession = GameSession.startingDailyChallenge(
            date: date,
            size: targetSize,
            targetValue: controller.session.board.targetValue,
            bestScore: preservedBest
        )
        controller = RapidInputController(session: dailySession, maxQueueCapacity: controller.maxQueueCapacity)
        persistCurrentSession()
    }

    private func persistCurrentSession() {
        do {
            try store.save(controller.session)
            lastSaveError = nil
        } catch {
            lastSaveError = error
        }
    }
}
