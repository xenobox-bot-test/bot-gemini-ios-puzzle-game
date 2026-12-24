#if canImport(Combine) && canImport(SwiftUI)
import Combine
import Foundation
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct PuzzleGameAppScene: Scene {
    public let assembly: PuzzleGameAppAssembly
    public let dailyReferenceDate: Date

    public init(
        assembly: PuzzleGameAppAssembly,
        dailyReferenceDate: Date = Date()
    ) {
        self.assembly = assembly
        self.dailyReferenceDate = dailyReferenceDate
    }

    public var currentBoardSummary: GameBoardSummary {
        assembly.gameViewModel.currentBoardSummary
    }

    public var isBoardEmpty: Bool {
        assembly.gameViewModel.isBoardEmpty
    }

    public var isBoardFull: Bool {
        assembly.gameViewModel.isBoardFull
    }

    public var boardFillRatio: Double {
        assembly.gameViewModel.boardFillRatio
    }

    public var boardOccupiedCells: Int {
        assembly.gameViewModel.boardOccupiedCells
    }

    public var boardEmptyCells: Int {
        assembly.gameViewModel.boardEmptyCells
    }

    public var boardTotalCells: Int {
        assembly.gameViewModel.boardTotalCells
    }

    public var boardHighestTile: Int {
        assembly.gameViewModel.boardHighestTile
    }

    public var boardHasMergeableMove: Bool {
        assembly.gameViewModel.boardHasMergeableMove
    }

    public var boardFillPercentage: Int {
        assembly.gameViewModel.boardFillPercentage
    }

    public var boardAccessibilityDescription: String {
        assembly.gameViewModel.boardAccessibilityDescription
    }

    public var boardSize: Int {
        assembly.gameViewModel.boardSize
    }

    public var boardScore: Int {
        assembly.gameViewModel.boardScore
    }

    public var boardStatus: GameStatus {
        assembly.gameViewModel.boardStatus
    }

    public var isBoardPlaying: Bool {
        assembly.gameViewModel.isBoardPlaying
    }

    public var isBoardWon: Bool {
        assembly.gameViewModel.isBoardWon
    }

    public var isBoardLost: Bool {
        assembly.gameViewModel.isBoardLost
    }

    public var boardSummaryAccessibilityLabel: String {
        currentBoardSummary.accessibilityDescription
    }

    public var suggestedMoveDirection: MoveDirection? {
        assembly.gameViewModel.suggestedMoveDirection
    }

    public func mergeScore(for direction: MoveDirection) -> Int {
        assembly.gameViewModel.mergeScore(for: direction)
    }

    public var suggestedMoveMergeScore: Int {
        assembly.gameViewModel.suggestedMoveMergeScore
    }

    public var hasMergeableSuggestedMove: Bool {
        assembly.gameViewModel.hasMergeableSuggestedMove
    }

    public var isMoveHintVisible: Bool {
        makeRootScreen().isMoveHintVisible
    }

    public var moveHintAccessibilityLabel: String {
        makeRootScreen().moveHintAccessibilityLabel
    }

    public var moveHintButtonAccessibilityHint: String {
        makeRootScreen().moveHintButtonAccessibilityHint
    }

    public func triggerSuggestedMove() {
        makeRootScreen().triggerSuggestedMove()
    }

    public var dailyBadgeSummary: DailyChallengeBadgeSummary? {
        makeRootScreen().dailyBadgeSummary
    }

    public func resetAchievements() {
        assembly.resetAchievements()
    }

    public func resetGameStatistics() {
        assembly.resetGameStatistics()
    }

    public func resetAllPlayerProgress() {
        assembly.resetAllPlayerProgress()
    }

    public func makeRootScreen() -> PuzzleGameScreen {
        assembly.makeScreen(dailyReferenceDate: dailyReferenceDate)
    }

    public var body: some Scene {
        WindowGroup {
            makeRootScreen()
        }
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct PuzzleGameApp: App {
    public let assembly: PuzzleGameAppAssembly
    public let dailyReferenceDate: Date

    public init() {
        let storageDirectory = Self.defaultStorageDirectoryURL()
        self.assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: storageDirectory,
            generator: SeededGenerator(seed: 1)
        )
        self.dailyReferenceDate = Date()
    }

    public init(
        assembly: PuzzleGameAppAssembly,
        dailyReferenceDate: Date = Date()
    ) {
        self.assembly = assembly
        self.dailyReferenceDate = dailyReferenceDate
    }

    public static func defaultStorageDirectoryURL(fileManager: FileManager = .default) -> URL {
        if let baseURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            return baseURL.appendingPathComponent("PuzzleGame", isDirectory: true)
        }
        return fileManager.temporaryDirectory.appendingPathComponent("PuzzleGame", isDirectory: true)
    }

    public var currentBoardSummary: GameBoardSummary {
        assembly.gameViewModel.currentBoardSummary
    }

    public var isBoardEmpty: Bool {
        assembly.gameViewModel.isBoardEmpty
    }

    public var isBoardFull: Bool {
        assembly.gameViewModel.isBoardFull
    }

    public var boardFillRatio: Double {
        assembly.gameViewModel.boardFillRatio
    }

    public var boardOccupiedCells: Int {
        assembly.gameViewModel.boardOccupiedCells
    }

    public var boardEmptyCells: Int {
        assembly.gameViewModel.boardEmptyCells
    }

    public var boardTotalCells: Int {
        assembly.gameViewModel.boardTotalCells
    }

    public var boardHighestTile: Int {
        assembly.gameViewModel.boardHighestTile
    }

    public var boardHasMergeableMove: Bool {
        assembly.gameViewModel.boardHasMergeableMove
    }

    public var boardFillPercentage: Int {
        assembly.gameViewModel.boardFillPercentage
    }

    public var boardAccessibilityDescription: String {
        assembly.gameViewModel.boardAccessibilityDescription
    }

    public var boardSize: Int {
        assembly.gameViewModel.boardSize
    }

    public var boardScore: Int {
        assembly.gameViewModel.boardScore
    }

    public var boardStatus: GameStatus {
        assembly.gameViewModel.boardStatus
    }

    public var isBoardPlaying: Bool {
        assembly.gameViewModel.isBoardPlaying
    }

    public var isBoardWon: Bool {
        assembly.gameViewModel.isBoardWon
    }

    public var isBoardLost: Bool {
        assembly.gameViewModel.isBoardLost
    }

    public var boardSummaryAccessibilityLabel: String {
        currentBoardSummary.accessibilityDescription
    }

    public var suggestedMoveDirection: MoveDirection? {
        assembly.gameViewModel.suggestedMoveDirection
    }

    public func mergeScore(for direction: MoveDirection) -> Int {
        assembly.gameViewModel.mergeScore(for: direction)
    }

    public var suggestedMoveMergeScore: Int {
        assembly.gameViewModel.suggestedMoveMergeScore
    }

    public var hasMergeableSuggestedMove: Bool {
        assembly.gameViewModel.hasMergeableSuggestedMove
    }

    public var isMoveHintVisible: Bool {
        makeScene().isMoveHintVisible
    }

    public var moveHintAccessibilityLabel: String {
        makeScene().moveHintAccessibilityLabel
    }

    public var moveHintButtonAccessibilityHint: String {
        makeScene().moveHintButtonAccessibilityHint
    }

    public func triggerSuggestedMove() {
        makeScene().triggerSuggestedMove()
    }

    public func makeScene() -> PuzzleGameAppScene {
        PuzzleGameAppScene(
            assembly: assembly,
            dailyReferenceDate: dailyReferenceDate
        )
    }

    public var body: some Scene {
        makeScene()
    }
}
#endif
