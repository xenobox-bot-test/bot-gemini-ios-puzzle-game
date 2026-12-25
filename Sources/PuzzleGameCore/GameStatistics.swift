import Foundation

public enum GameHistoryMode: String, Codable, Equatable, Sendable {
    case classic
    case daily
    case endless

    public var displayName: String {
        switch self {
        case .classic:
            return "Classic"
        case .daily:
            return "Daily"
        case .endless:
            return "Endless"
        }
    }
}

public enum GameHistoryFilter: String, CaseIterable, Equatable, Sendable {
    case all
    case classic
    case daily
    case endless

    public var displayName: String {
        switch self {
        case .all:
            return "All"
        case .classic:
            return "Classic"
        case .daily:
            return "Daily"
        case .endless:
            return "Endless"
        }
    }

    public func matches(_ entry: GameHistoryEntry) -> Bool {
        switch self {
        case .all:
            return true
        case .classic:
            return entry.mode == .classic
        case .daily:
            return entry.mode == .daily
        case .endless:
            return entry.mode == .endless
        }
    }
}

public enum GameHistorySortOrder: String, CaseIterable, Equatable, Sendable {
    case newest
    case highestScore

    public var displayName: String {
        switch self {
        case .newest:
            return "Newest"
        case .highestScore:
            return "Top Score"
        }
    }

    public func sort(_ entries: [GameHistoryEntry]) -> [GameHistoryEntry] {
        entries.enumerated().sorted { lhs, rhs in
            switch self {
            case .newest:
                if lhs.element.finishedAt != rhs.element.finishedAt {
                    return lhs.element.finishedAt > rhs.element.finishedAt
                }
                return lhs.offset < rhs.offset
            case .highestScore:
                if lhs.element.score != rhs.element.score {
                    return lhs.element.score > rhs.element.score
                }
                if lhs.element.finishedAt != rhs.element.finishedAt {
                    return lhs.element.finishedAt > rhs.element.finishedAt
                }
                return lhs.offset < rhs.offset
            }
        }.map(\.element)
    }
}

public enum GameHistoryBoardSizeFilter: String, CaseIterable, Equatable, Sendable {
    case all
    case fourByFour
    case fiveByFive

    public var displayName: String {
        switch self {
        case .all:
            return "All Sizes"
        case .fourByFour:
            return "4×4"
        case .fiveByFive:
            return "5×5"
        }
    }

    public func matches(_ entry: GameHistoryEntry) -> Bool {
        switch self {
        case .all:
            return true
        case .fourByFour:
            return entry.boardSize == 4
        case .fiveByFive:
            return entry.boardSize == 5
        }
    }
}

public struct GameHistoryEntry: Equatable, Codable, Identifiable, Sendable {
    public let id: UUID
    public let score: Int
    public let highestTile: Int
    public let boardSize: Int
    public let mode: GameHistoryMode
    public let didWin: Bool
    public let bestCombo: Int
    public let finishedAt: Date

    public init(
        id: UUID = UUID(),
        score: Int,
        highestTile: Int,
        boardSize: Int = 4,
        mode: GameHistoryMode = .classic,
        didWin: Bool,
        bestCombo: Int = 0,
        finishedAt: Date = Date()
    ) {
        self.id = id
        self.score = max(0, score)
        self.highestTile = max(0, highestTile)
        self.boardSize = max(2, boardSize)
        self.mode = mode
        self.didWin = didWin
        self.bestCombo = max(0, bestCombo)
        self.finishedAt = finishedAt
    }

    public var outcomeText: String {
        didWin ? "Win" : "Loss"
    }

    public var summaryLine: String {
        "\(mode.displayName) · \(boardSize)×\(boardSize) · \(outcomeText) · \(score) pts · Max \(highestTile) · Combo \(bestCombo)"
    }
}

public struct GameStatisticsSnapshot: Equatable, Codable, Sendable {
    public static let defaultMaxHistoryCount = 20

    public private(set) var totalGamesPlayed: Int
    public private(set) var totalWins: Int
    public private(set) var bestScore: Int
    public private(set) var highestTile: Int
    public private(set) var bestCombo: Int
    public private(set) var dailyCompletions: Int
    public private(set) var recentGames: [GameHistoryEntry]

    private enum CodingKeys: String, CodingKey {
        case totalGamesPlayed
        case totalWins
        case bestScore
        case highestTile
        case bestCombo
        case dailyCompletions
        case recentGames
    }

    public init(
        totalGamesPlayed: Int = 0,
        totalWins: Int = 0,
        bestScore: Int = 0,
        highestTile: Int = 0,
        bestCombo: Int = 0,
        dailyCompletions: Int = 0,
        recentGames: [GameHistoryEntry] = []
    ) {
        self.totalGamesPlayed = max(0, totalGamesPlayed)
        if self.totalGamesPlayed == 0 {
            self.totalWins = 0
            self.bestScore = 0
            self.highestTile = 0
            self.bestCombo = 0
            self.dailyCompletions = 0
            self.recentGames = []
        } else {
            self.totalWins = max(0, min(totalWins, self.totalGamesPlayed))
            self.bestScore = max(0, bestScore)
            self.highestTile = max(0, highestTile)
            self.bestCombo = max(0, bestCombo)
            self.dailyCompletions = max(0, min(dailyCompletions, self.totalGamesPlayed))
            self.recentGames = recentGames
        }
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let totalGamesPlayed = try container.decodeIfPresent(Int.self, forKey: .totalGamesPlayed) ?? 0
        let totalWins = try container.decodeIfPresent(Int.self, forKey: .totalWins) ?? 0
        let bestScore = try container.decodeIfPresent(Int.self, forKey: .bestScore) ?? 0
        let highestTile = try container.decodeIfPresent(Int.self, forKey: .highestTile) ?? 0
        let bestCombo = try container.decodeIfPresent(Int.self, forKey: .bestCombo) ?? 0
        let dailyCompletions = try container.decodeIfPresent(Int.self, forKey: .dailyCompletions) ?? 0
        let recentGames = try container.decodeIfPresent([GameHistoryEntry].self, forKey: .recentGames) ?? []
        self.init(
            totalGamesPlayed: totalGamesPlayed,
            totalWins: totalWins,
            bestScore: bestScore,
            highestTile: highestTile,
            bestCombo: bestCombo,
            dailyCompletions: dailyCompletions,
            recentGames: recentGames
        )
    }

    public var hasPlayedGames: Bool {
        totalGamesPlayed > 0
    }

    public var winRate: Double {
        guard totalGamesPlayed > 0 else {
            return 0
        }
        return Double(totalWins) / Double(totalGamesPlayed)
    }

    public var winPercentage: Int {
        Int((winRate * 100.0).rounded())
    }

    private var orderedRecentGamesNewestFirst: [GameHistoryEntry] {
        recentGames
            .enumerated()
            .sorted { lhs, rhs in
                if lhs.element.finishedAt != rhs.element.finishedAt {
                    return lhs.element.finishedAt > rhs.element.finishedAt
                }
                return lhs.offset < rhs.offset
            }
            .map(\.element)
    }

    public var currentWinStreak: Int {
        guard totalWins > 0 else {
            return 0
        }
        var streak = 0
        for entry in orderedRecentGamesNewestFirst {
            if entry.didWin {
                streak += 1
            } else {
                break
            }
        }
        return min(streak, totalWins)
    }

    public var longestRecentWinStreak: Int {
        guard totalWins > 0 else {
            return 0
        }
        var longest = 0
        var current = 0
        for entry in orderedRecentGamesNewestFirst {
            if entry.didWin {
                current += 1
                longest = max(longest, current)
            } else {
                current = 0
            }
        }
        return min(longest, totalWins)
    }

    public var recentDailyGamesCount: Int {
        guard dailyCompletions > 0 else {
            return 0
        }
        return min(recentGames.filter { $0.mode == .daily }.count, dailyCompletions)
    }

    public var recentDailyWinsCount: Int {
        guard totalWins > 0 && dailyCompletions > 0 else {
            return 0
        }
        return min(recentGames.filter { $0.mode == .daily && $0.didWin }.count, min(totalWins, dailyCompletions))
    }

    public var recentDailyWinPercentage: Int? {
        let count = recentDailyGamesCount
        guard count > 0 else {
            return nil
        }
        return Int((Double(recentDailyWinsCount) / Double(count) * 100.0).rounded())
    }

    public mutating func apply(
        _ input: GameStatisticsRecordInput,
        maxHistoryCount: Int = GameStatisticsSnapshot.defaultMaxHistoryCount
    ) {
        totalGamesPlayed += 1
        if input.didWin {
            totalWins += 1
        }
        bestScore = max(bestScore, input.score)
        highestTile = max(highestTile, input.highestTile)
        bestCombo = max(bestCombo, input.bestCombo)
        if input.isDailyChallenge {
            dailyCompletions += 1
        }

        let mode: GameHistoryMode
        if input.isEndlessMode {
            mode = .endless
        } else if input.isDailyChallenge {
            mode = .daily
        } else {
            mode = .classic
        }
        let entry = GameHistoryEntry(
            score: input.score,
            highestTile: input.highestTile,
            boardSize: input.boardSize,
            mode: mode,
            didWin: input.didWin,
            bestCombo: input.bestCombo,
            finishedAt: input.finishedAt
        )
        let cap = max(0, maxHistoryCount)
        if cap == 0 {
            recentGames = []
        } else {
            recentGames.insert(entry, at: 0)
            recentGames = recentGames
                .enumerated()
                .sorted { lhs, rhs in
                    if lhs.element.finishedAt != rhs.element.finishedAt {
                        return lhs.element.finishedAt > rhs.element.finishedAt
                    }
                    return lhs.offset < rhs.offset
                }
                .map(\.element)
            if recentGames.count > cap {
                recentGames = Array(recentGames.prefix(cap))
            }
        }
    }
}

public struct GameStatisticsRecordInput: Equatable, Sendable {
    public let score: Int
    public let highestTile: Int
    public let bestCombo: Int
    public let didWin: Bool
    public let isDailyChallenge: Bool
    public let boardSize: Int
    public let isEndlessMode: Bool
    public let finishedAt: Date

    public init(
        score: Int,
        highestTile: Int,
        bestCombo: Int = 0,
        didWin: Bool,
        isDailyChallenge: Bool = false,
        boardSize: Int = 4,
        isEndlessMode: Bool = false,
        finishedAt: Date = Date()
    ) {
        self.score = max(0, score)
        self.highestTile = max(0, highestTile)
        self.bestCombo = max(0, bestCombo)
        self.didWin = didWin
        self.isDailyChallenge = isDailyChallenge
        self.boardSize = max(2, boardSize)
        self.isEndlessMode = isEndlessMode
        self.finishedAt = finishedAt
    }
}

public struct GameStatisticsTracker: Equatable, Sendable {
    public private(set) var snapshot: GameStatisticsSnapshot
    public let maxHistoryCount: Int

    public init(
        snapshot: GameStatisticsSnapshot = GameStatisticsSnapshot(),
        maxHistoryCount: Int = GameStatisticsSnapshot.defaultMaxHistoryCount
    ) {
        self.snapshot = snapshot
        self.maxHistoryCount = max(0, maxHistoryCount)
    }

    public mutating func recordGame(_ input: GameStatisticsRecordInput) {
        snapshot.apply(input, maxHistoryCount: maxHistoryCount)
    }

    public mutating func reset() {
        snapshot = GameStatisticsSnapshot()
    }

    public var summaryText: String {
        guard snapshot.hasPlayedGames else {
            return "No games played yet"
        }
        let gamesLabel = snapshot.totalGamesPlayed == 1 ? "Game" : "Games"
        var parts = ["\(snapshot.totalGamesPlayed) \(gamesLabel)"]
        if snapshot.totalWins > 0 {
            parts.append("\(snapshot.winPercentage)% Win Rate")
        }
        if snapshot.bestScore > 0 {
            parts.append("Best \(snapshot.bestScore)")
        }
        let current = snapshot.currentWinStreak
        let longest = snapshot.longestRecentWinStreak
        if current > 0 {
            if longest > current {
                parts.append("Streak \(current) (Best \(longest))")
            } else {
                parts.append("Streak \(current)")
            }
        } else if longest > 1 {
            parts.append("Best Recent Streak \(longest)")
        }
        return parts.joined(separator: " · ")
    }
}

public protocol GameStatisticsStore {
    func load() -> GameStatisticsSnapshot
    func save(_ snapshot: GameStatisticsSnapshot) throws
}

public final class InMemoryGameStatisticsStore: GameStatisticsStore {
    private var stored: GameStatisticsSnapshot

    public init(initial: GameStatisticsSnapshot = GameStatisticsSnapshot()) {
        self.stored = initial
    }

    public func load() -> GameStatisticsSnapshot {
        stored
    }

    public func save(_ snapshot: GameStatisticsSnapshot) throws {
        stored = snapshot
    }
}

public final class UserDefaultsGameStatisticsStore: GameStatisticsStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.statistics.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
        self.encoder = JSONEncoder()
        self.decoder = JSONDecoder()
    }

    public func load() -> GameStatisticsSnapshot {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(GameStatisticsSnapshot.self, from: data) else {
            return GameStatisticsSnapshot()
        }
        return decoded
    }

    public func save(_ snapshot: GameStatisticsSnapshot) throws {
        let data = try encoder.encode(snapshot)
        userDefaults.set(data, forKey: key)
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct GameStatisticsSummaryView: View {
    public let snapshot: GameStatisticsSnapshot

    public init(snapshot: GameStatisticsSnapshot) {
        self.snapshot = snapshot
    }

    public var metricRows: [(label: String, value: String)] {
        [
            ("Games Played", "\(snapshot.totalGamesPlayed)"),
            ("Wins", "\(snapshot.totalWins)"),
            ("Win Rate", "\(snapshot.winPercentage)%"),
            ("Best Score", "\(snapshot.bestScore)"),
            ("Highest Tile", "\(snapshot.highestTile)"),
            ("Best Combo", "\(snapshot.bestCombo)"),
            ("Daily Completions", "\(snapshot.dailyCompletions)")
        ]
    }

    public var winStreakBadgeText: String? {
        if snapshot.currentWinStreak > 0 {
            return "Win Streak: \(snapshot.currentWinStreak)"
        }
        if snapshot.longestRecentWinStreak > 1 {
            return "Best Recent Streak: \(snapshot.longestRecentWinStreak)"
        }
        return nil
    }

    public var winStreakAccessibilityLabel: String? {
        if snapshot.currentWinStreak > 0 {
            let noun = snapshot.currentWinStreak == 1 ? "win" : "wins"
            return "Current win streak, \(snapshot.currentWinStreak) \(noun)"
        }
        if snapshot.longestRecentWinStreak > 1 {
            return "Best recent win streak, \(snapshot.longestRecentWinStreak) wins"
        }
        return nil
    }

    public var recentDailySummaryText: String? {
        guard let percentage = snapshot.recentDailyWinPercentage else {
            return nil
        }
        let wins = snapshot.recentDailyWinsCount
        let games = snapshot.recentDailyGamesCount
        if wins == 0 {
            return "Daily Recent: \(games) played, 0 won"
        }
        return "Daily Recent: \(wins)/\(games) won (\(percentage)%)"
    }

    public var recentDailyAccessibilityLabel: String? {
        guard let percentage = snapshot.recentDailyWinPercentage else {
            return nil
        }
        let wins = snapshot.recentDailyWinsCount
        let games = snapshot.recentDailyGamesCount
        let noun = games == 1 ? "game" : "games"
        if wins == 0 {
            return "Recent daily challenge, \(games) \(noun) played, no wins yet"
        }
        return "Recent daily challenge, \(wins) of \(games) \(noun) won, \(percentage)%"
    }

    public var emptyStateText: String? {
        snapshot.hasPlayedGames ? nil : "No games played yet"
    }

    public var displayedMetricRows: [(label: String, value: String)] {
        snapshot.hasPlayedGames ? metricRows : []
    }

    private func lowercasedFirst(_ text: String) -> String {
        guard let first = text.first else {
            return text
        }
        return first.lowercased() + text.dropFirst()
    }

    public var accessibilitySummary: String {
        if !snapshot.hasPlayedGames {
            return "Statistics, no games played yet"
        }
        let gamesNoun = snapshot.totalGamesPlayed == 1 ? "game" : "games"
        let winsNoun = snapshot.totalWins == 1 ? "win" : "wins"
        var parts = [
            "Statistics",
            "\(snapshot.totalGamesPlayed) \(gamesNoun)",
            "\(snapshot.totalWins) \(winsNoun)"
        ]
        if snapshot.totalWins > 0 {
            parts.append("\(snapshot.winPercentage)% win rate")
        }
        if snapshot.bestScore > 0 {
            parts.append("best score \(snapshot.bestScore)")
        }
        if snapshot.highestTile > 0 {
            parts.append("highest tile \(snapshot.highestTile)")
        }
        if snapshot.bestCombo > 0 {
            parts.append("best combo \(snapshot.bestCombo)")
        }
        if snapshot.dailyCompletions > 0 {
            let dailyNoun = snapshot.dailyCompletions == 1 ? "daily completion" : "daily completions"
            parts.append("\(snapshot.dailyCompletions) \(dailyNoun)")
        }
        if let winStreakAccessibilityLabel {
            parts.append(lowercasedFirst(winStreakAccessibilityLabel))
            if snapshot.currentWinStreak > 0 && snapshot.longestRecentWinStreak > snapshot.currentWinStreak {
                parts.append("best recent win streak, \(snapshot.longestRecentWinStreak) wins")
            }
        }
        if let recentDailyAccessibilityLabel {
            parts.append(lowercasedFirst(recentDailyAccessibilityLabel))
        }
        return parts.joined(separator: ", ")
    }

    public var shareSummaryText: String {
        let trackerSummary = GameStatisticsTracker(snapshot: snapshot).summaryText
        guard snapshot.hasPlayedGames else {
            return trackerSummary
        }
        var summary = trackerSummary
        if snapshot.highestTile > 0 {
            summary += " · Highest Tile \(snapshot.highestTile)"
        }
        if snapshot.bestCombo > 0 {
            summary += " · Best Combo \(snapshot.bestCombo)"
        }
        if snapshot.dailyCompletions > 0 {
            summary += " · Daily \(snapshot.dailyCompletions)"
        }
        if let percentage = snapshot.recentDailyWinPercentage {
            let wins = snapshot.recentDailyWinsCount
            let games = snapshot.recentDailyGamesCount
            if wins == 0 {
                summary += " · Daily Played \(games) (0 won)"
            } else {
                summary += " · Daily Won \(wins)/\(games) (\(percentage)%)"
            }
        }
        return summary
    }

    public var clampedWinPercentage: Int {
        guard snapshot.hasPlayedGames else {
            return 0
        }
        return min(100, max(0, snapshot.winPercentage))
    }

    public var winRateProgress: Double {
        Double(clampedWinPercentage) / 100.0
    }

    public var winRateBadgeText: String? {
        guard snapshot.hasPlayedGames else {
            return nil
        }
        return "\(clampedWinPercentage)% Win"
    }

    public var winRateAccentColor: Color {
        if clampedWinPercentage >= 50 {
            return .green
        }
        return clampedWinPercentage > 0 ? .accentColor : .secondary
    }

    public var isWinStreakActive: Bool {
        snapshot.currentWinStreak > 0
    }

    public var winStreakSystemImage: String {
        isWinStreakActive ? "flame.fill" : "chart.line.uptrend.xyaxis"
    }

    public var shouldShowWinRateBar: Bool {
        snapshot.hasPlayedGames
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "chart.bar.fill")
                    .foregroundColor(.accentColor)
                    .accessibilityHidden(true)
                Text("Statistics")
                    .font(.headline)
                    .lineLimit(1)
                Spacer()
                if let winRateBadgeText {
                    Text(winRateBadgeText)
                        .font(.caption2.weight(.semibold))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(winRateAccentColor.opacity(0.16))
                        .foregroundColor(winRateAccentColor)
                        .clipShape(Capsule())
                }
            }
            if let emptyStateText {
                Text(emptyStateText)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            if shouldShowWinRateBar {
                ProgressView(value: winRateProgress, total: 1.0)
                    .accentColor(winRateAccentColor)
                    .accessibilityHidden(true)
            }
            if let winStreakBadgeText, let winStreakAccessibilityLabel {
                HStack(spacing: 4) {
                    Image(systemName: winStreakSystemImage)
                        .font(.caption2)
                        .accessibilityHidden(true)
                    Text(winStreakBadgeText)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background((isWinStreakActive ? Color.orange : Color.secondary).opacity(0.15))
                .foregroundColor(isWinStreakActive ? .orange : .secondary)
                .clipShape(Capsule())
                .accessibilityElement(children: .combine)
                .accessibilityLabel(Text(winStreakAccessibilityLabel))
            }
            if let recentDailySummaryText, let recentDailyAccessibilityLabel {
                HStack(spacing: 4) {
                    Image(systemName: "calendar")
                        .font(.caption2)
                        .accessibilityHidden(true)
                    Text(recentDailySummaryText)
                        .font(.caption)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.secondary.opacity(0.12))
                .foregroundColor(.secondary)
                .clipShape(Capsule())
                .accessibilityElement(children: .combine)
                .accessibilityLabel(Text(recentDailyAccessibilityLabel))
            }
            ForEach(Array(displayedMetricRows.enumerated()), id: \.offset) { _, row in
                HStack {
                    Text(row.label)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(row.value)
                        .font(.subheadline.weight(.semibold))
                }
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.secondary.opacity(0.2), lineWidth: 1)
        )
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(accessibilitySummary))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public enum GameHistoryHighestTileBreakdownSort: String, CaseIterable, Equatable, Sendable {
    case tileValueDescending
    case frequencyDescending

    public var displayName: String {
        switch self {
        case .tileValueDescending:
            return "Tile"
        case .frequencyDescending:
            return "Count"
        }
    }

    public var accessibilityName: String {
        switch self {
        case .tileValueDescending:
            return "highest tile value"
        case .frequencyDescending:
            return "frequency"
        }
    }
}

@available(macOS 11.0, iOS 14.0, *)
enum GameHistoryTextNormalization {
    static func normalizedSummaryText(_ text: String) -> String {
        text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

public struct GameHistorySummaryView: View {
    public let entries: [GameHistoryEntry]
    public let selectedFilter: GameHistoryFilter
    public let selectedBoardSizeFilter: GameHistoryBoardSizeFilter
    public let selectedSortOrder: GameHistorySortOrder
    public let onSelectFilter: ((GameHistoryFilter) -> Void)?
    public let onSelectBoardSizeFilter: ((GameHistoryBoardSizeFilter) -> Void)?
    public let onSelectSortOrder: ((GameHistorySortOrder) -> Void)?
    public let onResetFilters: (() -> Void)?
    public let lastSharedSummaryText: String?
    public let onShareSummary: ((String) -> Void)?
    public let maxDisplayedHighestTileBuckets: Int?
    public let isHighestTileBreakdownExpanded: Bool
    public let onToggleHighestTileBreakdownExpanded: ((Bool) -> Void)?
    public let highestTileBreakdownSort: GameHistoryHighestTileBreakdownSort
    public let onSelectHighestTileBreakdownSort: ((GameHistoryHighestTileBreakdownSort) -> Void)?

    public init(
        entries: [GameHistoryEntry],
        selectedFilter: GameHistoryFilter = .all,
        selectedBoardSizeFilter: GameHistoryBoardSizeFilter = .all,
        selectedSortOrder: GameHistorySortOrder = .newest,
        onSelectFilter: ((GameHistoryFilter) -> Void)? = nil,
        onSelectBoardSizeFilter: ((GameHistoryBoardSizeFilter) -> Void)? = nil,
        onSelectSortOrder: ((GameHistorySortOrder) -> Void)? = nil,
        onResetFilters: (() -> Void)? = nil,
        lastSharedSummaryText: String? = nil,
        onShareSummary: ((String) -> Void)? = nil,
        maxDisplayedHighestTileBuckets: Int? = nil,
        isHighestTileBreakdownExpanded: Bool = false,
        onToggleHighestTileBreakdownExpanded: ((Bool) -> Void)? = nil,
        highestTileBreakdownSort: GameHistoryHighestTileBreakdownSort = .tileValueDescending,
        onSelectHighestTileBreakdownSort: ((GameHistoryHighestTileBreakdownSort) -> Void)? = nil
    ) {
        self.entries = entries
        self.selectedFilter = selectedFilter
        self.selectedBoardSizeFilter = selectedBoardSizeFilter
        self.selectedSortOrder = selectedSortOrder
        self.onSelectFilter = onSelectFilter
        self.onSelectBoardSizeFilter = onSelectBoardSizeFilter
        self.onSelectSortOrder = onSelectSortOrder
        self.onResetFilters = onResetFilters
        self.lastSharedSummaryText = lastSharedSummaryText
        self.onShareSummary = onShareSummary
        self.maxDisplayedHighestTileBuckets = maxDisplayedHighestTileBuckets
        self.isHighestTileBreakdownExpanded = isHighestTileBreakdownExpanded
        self.onToggleHighestTileBreakdownExpanded = onToggleHighestTileBreakdownExpanded
        self.highestTileBreakdownSort = highestTileBreakdownSort
        self.onSelectHighestTileBreakdownSort = onSelectHighestTileBreakdownSort
    }

    public var filteredEntries: [GameHistoryEntry] {
        selectedSortOrder.sort(
            entries.filter { entry in
                selectedFilter.matches(entry) && selectedBoardSizeFilter.matches(entry)
            }
        )
    }

    public var emptyStateText: String {
        switch (selectedFilter, selectedBoardSizeFilter) {
        case (.all, .all):
            return "No games played yet"
        case (.all, _):
            return "No \(selectedBoardSizeFilter.displayName) games yet"
        case (_, .all):
            return "No \(selectedFilter.displayName) games yet"
        default:
            return "No \(selectedFilter.displayName) \(selectedBoardSizeFilter.displayName) games yet"
        }
    }

    public var displayedLines: [String] {
        filteredEntries.map(\.summaryLine)
    }

    public var filteredBestScore: Int {
        filteredEntries.map { max(0, $0.score) }.max() ?? 0
    }

    public var filteredLowestScore: Int {
        filteredEntries.map { max(0, $0.score) }.min() ?? 0
    }

    public var filteredScoreRangeText: String? {
        guard !filteredEntries.isEmpty else {
            return nil
        }
        if filteredLowestScore == filteredBestScore {
            return "Range \(filteredBestScore) pts"
        }
        return "Range \(filteredLowestScore)–\(filteredBestScore) pts"
    }

    public var filteredScoreRangeAccessibilityText: String? {
        guard !filteredEntries.isEmpty else {
            return nil
        }
        if filteredLowestScore == filteredBestScore {
            return "Filtered score range, \(filteredBestScore) points"
        }
        return "Filtered score range, \(filteredLowestScore) to \(filteredBestScore) points"
    }

    private var filteredModeCounts: [(mode: GameHistoryFilter, count: Int)] {
        let orderedModes: [GameHistoryFilter] = [.classic, .daily, .endless]
        return orderedModes.compactMap { mode in
            let count = filteredEntries.filter { mode.matches($0) }.count
            guard count > 0 else {
                return nil
            }
            return (mode: mode, count: count)
        }
    }

    public var shouldShowModeBreakdown: Bool {
        filteredModeCounts.count > 1
    }

    public var filteredModeBreakdownText: String? {
        guard !filteredEntries.isEmpty else {
            return nil
        }
        let parts = filteredModeCounts.map { "\($0.mode.displayName) \($0.count)" }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    public var filteredModeBreakdownAccessibilityText: String? {
        guard !filteredEntries.isEmpty else {
            return nil
        }
        let parts = filteredModeCounts.map { item -> String in
            let noun = item.count == 1 ? "game" : "games"
            return "\(item.mode.displayName) \(item.count) \(noun)"
        }
        return parts.isEmpty ? nil : "Filtered modes, \(parts.joined(separator: ", "))"
    }

    private var filteredBoardSizeCounts: [(boardSize: Int, count: Int)] {
        var counts: [Int: Int] = [:]
        for entry in filteredEntries {
            let size = max(2, entry.boardSize)
            counts[size, default: 0] += 1
        }
        return counts.keys.sorted().map { (boardSize: $0, count: counts[$0] ?? 0) }
    }

    public var shouldShowBoardSizeBreakdown: Bool {
        filteredBoardSizeCounts.count > 1
    }

    public var filteredBoardSizeBreakdownText: String? {
        guard !filteredEntries.isEmpty else {
            return nil
        }
        let parts = filteredBoardSizeCounts.map { "\($0.boardSize)×\($0.boardSize) \($0.count)" }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    public var filteredBoardSizeBreakdownAccessibilityText: String? {
        guard !filteredEntries.isEmpty else {
            return nil
        }
        let parts = filteredBoardSizeCounts.map { item -> String in
            let noun = item.count == 1 ? "game" : "games"
            return "\(item.boardSize)×\(item.boardSize) \(item.count) \(noun)"
        }
        return parts.isEmpty ? nil : "Filtered board sizes, \(parts.joined(separator: ", "))"
    }

    public var filteredWinCount: Int {
        filteredEntries.filter(\.didWin).count
    }

    public var filteredWinPercentage: Int {
        guard !filteredEntries.isEmpty else {
            return 0
        }
        return Int((Double(filteredWinCount) / Double(filteredEntries.count) * 100.0).rounded())
    }

    public var filteredHighestTile: Int {
        filteredEntries.map { max(0, $0.highestTile) }.max() ?? 0
    }

    private var filteredHighestTileCounts: [(tile: Int, count: Int)] {
        var counts: [Int: Int] = [:]
        for entry in filteredEntries {
            let tile = max(0, entry.highestTile)
            counts[tile, default: 0] += 1
        }
        let items = counts.map { (tile: $0.key, count: $0.value) }
        switch highestTileBreakdownSort {
        case .tileValueDescending:
            return items.sorted { $0.tile > $1.tile }
        case .frequencyDescending:
            return items.sorted { lhs, rhs in
                if lhs.count != rhs.count {
                    return lhs.count > rhs.count
                }
                return lhs.tile > rhs.tile
            }
        }
    }

    private var displayedHighestTileCounts: (visible: [(tile: Int, count: Int)], hiddenCount: Int) {
        let all = filteredHighestTileCounts
        guard !isHighestTileBreakdownExpanded, let limit = maxDisplayedHighestTileBuckets, limit > 0, all.count > limit else {
            return (visible: all, hiddenCount: 0)
        }
        return (visible: Array(all.prefix(limit)), hiddenCount: all.count - limit)
    }

    public var canToggleHighestTileBreakdownExpansion: Bool {
        guard let limit = maxDisplayedHighestTileBuckets, limit > 0 else {
            return false
        }
        return filteredHighestTileCounts.count > limit
    }

    public var shouldShowHighestTileBreakdownToggleButton: Bool {
        onToggleHighestTileBreakdownExpanded != nil && canToggleHighestTileBreakdownExpansion
    }

    public var highestTileBreakdownToggleTitle: String? {
        guard let limit = maxDisplayedHighestTileBuckets, limit > 0, filteredHighestTileCounts.count > limit else {
            return nil
        }
        if isHighestTileBreakdownExpanded {
            return "Show top \(limit)"
        }
        return "Show all \(filteredHighestTileCounts.count) tiles"
    }

    public var highestTileBreakdownToggleAccessibilityLabel: String? {
        guard let limit = maxDisplayedHighestTileBuckets, limit > 0, filteredHighestTileCounts.count > limit else {
            return nil
        }
        if isHighestTileBreakdownExpanded {
            let noun = limit == 1 ? "tile" : "tiles"
            return "Collapse highest tile breakdown to top \(limit) \(noun)"
        }
        return "Expand highest tile breakdown to show all \(filteredHighestTileCounts.count) tiles"
    }

    public func toggleHighestTileBreakdownExpanded() {
        guard canToggleHighestTileBreakdownExpansion, let onToggleHighestTileBreakdownExpanded else {
            return
        }
        onToggleHighestTileBreakdownExpanded(!isHighestTileBreakdownExpanded)
    }

    private func collapseHighestTileBreakdownIfNeeded() {
        if isHighestTileBreakdownExpanded {
            onToggleHighestTileBreakdownExpanded?(false)
        }
    }

    public func selectFilter(_ filter: GameHistoryFilter) {
        guard let onSelectFilter else {
            return
        }
        onSelectFilter(filter)
        if filter != selectedFilter {
            collapseHighestTileBreakdownIfNeeded()
        }
    }

    public func selectBoardSizeFilter(_ sizeFilter: GameHistoryBoardSizeFilter) {
        guard let onSelectBoardSizeFilter else {
            return
        }
        onSelectBoardSizeFilter(sizeFilter)
        if sizeFilter != selectedBoardSizeFilter {
            collapseHighestTileBreakdownIfNeeded()
        }
    }

    public func selectSortOrder(_ order: GameHistorySortOrder) {
        guard let onSelectSortOrder else {
            return
        }
        onSelectSortOrder(order)
        if order != selectedSortOrder {
            collapseHighestTileBreakdownIfNeeded()
        }
    }

    public func resetFilters() {
        guard let onResetFilters else {
            return
        }
        onResetFilters()
        if highestTileBreakdownSort != .tileValueDescending {
            onSelectHighestTileBreakdownSort?(.tileValueDescending)
        }
        collapseHighestTileBreakdownIfNeeded()
    }

    private var hasDistinctHighestTileBucketCounts: Bool {
        Set(filteredHighestTileCounts.map(\.count)).count > 1
    }

    public var shouldShowHighestTileBreakdownSortControls: Bool {
        onSelectHighestTileBreakdownSort != nil && hasDistinctHighestTileBucketCounts
    }

    public func highestTileBreakdownSortButtonAccessibilityLabel(
        for sort: GameHistoryHighestTileBreakdownSort
    ) -> String {
        let suffix = sort == highestTileBreakdownSort ? ", selected" : ""
        return "Sort highest tiles by \(sort.accessibilityName)\(suffix)"
    }

    public func selectHighestTileBreakdownSort(_ sort: GameHistoryHighestTileBreakdownSort) {
        guard let onSelectHighestTileBreakdownSort else {
            return
        }
        onSelectHighestTileBreakdownSort(sort)
        if sort != highestTileBreakdownSort {
            collapseHighestTileBreakdownIfNeeded()
        }
    }

    private var showsFrequencyTileBreakdownSortLabel: Bool {
        highestTileBreakdownSort == .frequencyDescending && hasDistinctHighestTileBucketCounts
    }

    private var fullFilteredHighestTileBreakdownText: String? {
        guard !filteredEntries.isEmpty else {
            return nil
        }
        let parts = filteredHighestTileCounts.map { "\($0.tile) ×\($0.count)" }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    public var filteredHighestTileBreakdownText: String? {
        guard !filteredEntries.isEmpty else {
            return nil
        }
        let displayed = displayedHighestTileCounts
        guard !displayed.visible.isEmpty else {
            return nil
        }
        var parts = displayed.visible.map { "\($0.tile) ×\($0.count)" }
        if displayed.hiddenCount > 0 {
            parts.append("+\(displayed.hiddenCount) more")
        }
        return parts.joined(separator: " · ")
    }

    public var filteredHighestTileBreakdownAccessibilityText: String? {
        guard !filteredEntries.isEmpty else {
            return nil
        }
        let displayed = displayedHighestTileCounts
        guard !displayed.visible.isEmpty else {
            return nil
        }
        var parts = displayed.visible.map { item -> String in
            let noun = item.count == 1 ? "game" : "games"
            return "\(item.tile) \(item.count) \(noun)"
        }
        if displayed.hiddenCount > 0 {
            let noun = displayed.hiddenCount == 1 ? "tile" : "tiles"
            parts.append("and \(displayed.hiddenCount) more \(noun)")
        }
        let prefix = showsFrequencyTileBreakdownSortLabel
            ? "Filtered highest tiles by frequency"
            : "Filtered highest tiles"
        return "\(prefix), \(parts.joined(separator: ", "))"
    }

    public var filteredBestCombo: Int {
        filteredEntries.map { max(0, $0.bestCombo) }.max() ?? 0
    }

    public var filteredAverageScore: Int {
        guard !filteredEntries.isEmpty else {
            return 0
        }
        let count = filteredEntries.count
        var quotient = 0
        var remainder = 0
        for entry in filteredEntries {
            let score = max(0, entry.score)
            quotient += score / count
            let r = score % count
            if r >= count - remainder {
                quotient += 1
                remainder -= (count - r)
            } else {
                remainder += r
            }
        }
        if remainder >= count - remainder && quotient < Int.max {
            quotient += 1
        }
        return max(0, quotient)
    }

    public var filteredAverageCombo: Int {
        guard !filteredEntries.isEmpty else {
            return 0
        }
        let count = filteredEntries.count
        var quotient = 0
        var remainder = 0
        for entry in filteredEntries {
            let combo = max(0, entry.bestCombo)
            quotient += combo / count
            let r = combo % count
            if r >= count - remainder {
                quotient += 1
                remainder -= (count - r)
            } else {
                remainder += r
            }
        }
        if remainder >= count - remainder && quotient < Int.max {
            quotient += 1
        }
        return max(0, quotient)
    }

    public var filteredAverageComboText: String? {
        guard !filteredEntries.isEmpty else {
            return nil
        }
        return "Avg Combo \(filteredAverageCombo)"
    }

    public var filteredAverageComboAccessibilityText: String? {
        guard !filteredEntries.isEmpty else {
            return nil
        }
        return "Filtered average combo, \(filteredAverageCombo)"
    }

    public var filteredLossCount: Int {
        max(0, filteredEntries.count - filteredWinCount)
    }

    public var filteredRecordText: String? {
        guard !filteredEntries.isEmpty else {
            return nil
        }
        return "\(filteredWinCount)W \(filteredLossCount)L"
    }

    public var filteredRecordAccessibilityText: String? {
        guard !filteredEntries.isEmpty else {
            return nil
        }
        let winWord = filteredWinCount == 1 ? "win" : "wins"
        let lossWord = filteredLossCount == 1 ? "loss" : "losses"
        return "\(filteredWinCount) \(winWord), \(filteredLossCount) \(lossWord)"
    }

    public var shareFilteredSummaryText: String? {
        guard !filteredEntries.isEmpty, let record = filteredRecordText else {
            return nil
        }
        let sizeSuffix = selectedBoardSizeFilter == .all ? "" : " (\(selectedBoardSizeFilter.displayName))"
        let sortSuffix = (selectedSortOrder != .newest && filteredEntries.count > 1) ? " · Sorted by \(selectedSortOrder.displayName)" : ""
        let header = "Puzzle History — \(selectedFilter.displayName)\(sizeSuffix)\(sortSuffix)"
        let stats = "Record: \(record) (\(filteredWinPercentage)% Win Rate)"
        let rangeSuffix = filteredScoreRangeText.map { " · \($0)" } ?? ""
        let scores = "Best: \(filteredBestScore) pts · Avg: \(filteredAverageScore) pts\(rangeSuffix)"
        let peaks = "Max Tile: \(filteredHighestTile) · Best Combo: \(filteredBestCombo) · Avg Combo: \(filteredAverageCombo)"
        var lines = [header, stats, scores, peaks]
        if let filteredModeBreakdownText {
            lines.append("Modes: \(filteredModeBreakdownText)")
        }
        if let filteredBoardSizeBreakdownText {
            lines.append("Sizes: \(filteredBoardSizeBreakdownText)")
        }
        if let fullFilteredHighestTileBreakdownText {
            let tilesLabel = showsFrequencyTileBreakdownSortLabel ? "Tiles (by count)" : "Tiles"
            lines.append("\(tilesLabel): \(fullFilteredHighestTileBreakdownText)")
        }
        return lines.joined(separator: "\n")
    }

    public var filteredSummaryText: String? {
        guard !filteredEntries.isEmpty else {
            return nil
        }
        return "Best \(filteredBestScore) pts · Avg \(filteredAverageScore) pts · \(filteredWinPercentage)% Win Rate · Max \(filteredHighestTile) · Combo \(filteredBestCombo)"
    }

    public var hiddenEntryCountText: String? {
        guard filteredEntries.isEmpty, !entries.isEmpty else {
            return nil
        }
        let noun = entries.count == 1 ? "game" : "games"
        return "\(entries.count) \(noun) hidden by filters"
    }

    public var hasActiveFilters: Bool {
        selectedFilter != .all
            || selectedBoardSizeFilter != .all
            || selectedSortOrder != .newest
            || (shouldShowHighestTileBreakdownSortControls && highestTileBreakdownSort != .tileValueDescending)
    }

    public var shouldShowResetFiltersButton: Bool {
        onResetFilters != nil && hasActiveFilters
    }

    public var shouldShowShareSummaryButton: Bool {
        onShareSummary != nil && shareFilteredSummaryText != nil
    }

    public var isCurrentSummaryCopied: Bool {
        guard let shareFilteredSummaryText, let lastSharedSummaryText else {
            return false
        }
        let normalizedShared = GameHistoryTextNormalization.normalizedSummaryText(lastSharedSummaryText)
        return normalizedShared == shareFilteredSummaryText
    }

    public var shareButtonTitle: String {
        isCurrentSummaryCopied ? "Copied" : "Share Summary"
    }

    public var shareButtonAccessibilityLabel: String {
        let base = isCurrentSummaryCopied ? "Filtered history summary copied" : "Share filtered history summary"
        var contextParts: [String] = []
        if selectedFilter != .all {
            contextParts.append(selectedFilter.displayName)
        }
        if selectedBoardSizeFilter != .all {
            contextParts.append(selectedBoardSizeFilter.displayName)
        }
        if selectedSortOrder != .newest && filteredEntries.count > 1 {
            contextParts.append("sorted by \(selectedSortOrder.displayName)")
        }
        if showsFrequencyTileBreakdownSortLabel {
            contextParts.append("tiles sorted by \(highestTileBreakdownSort.accessibilityName)")
        }
        guard !contextParts.isEmpty else {
            return base
        }
        return "\(base), \(contextParts.joined(separator: ", "))"
    }

    public func triggerShareSummary() {
        guard let text = shareFilteredSummaryText else {
            return
        }
        onShareSummary?(text)
    }

    public var shouldShowSortControls: Bool {
        onSelectSortOrder != nil && filteredEntries.count > 1
    }

    public var accessibilitySummary: String {
        let sizeSuffix = selectedBoardSizeFilter == .all ? "" : ", \(selectedBoardSizeFilter.displayName)"
        if filteredEntries.isEmpty {
            return "Recent Games, \(selectedFilter.displayName)\(sizeSuffix), \(emptyStateText)"
        }
        let noun = filteredEntries.count == 1 ? "game" : "games"
        var summary = "Recent Games, \(selectedFilter.displayName)\(sizeSuffix), \(filteredEntries.count) \(noun)"
        if selectedSortOrder != .newest && filteredEntries.count > 1 {
            summary += ", sorted by \(selectedSortOrder.displayName)"
        }
        if isCurrentSummaryCopied {
            summary += ", summary copied"
        }
        if canToggleHighestTileBreakdownExpansion {
            summary += isHighestTileBreakdownExpanded ? ", tile breakdown expanded" : ", tile breakdown collapsed"
        }
        if showsFrequencyTileBreakdownSortLabel {
            summary += ", tiles sorted by \(highestTileBreakdownSort.accessibilityName)"
        }
        return summary
    }

    public var historyCountBadgeText: String {
        "\(filteredEntries.count) shown"
    }

    public func isSelectedFilter(_ filter: GameHistoryFilter) -> Bool {
        selectedFilter == filter
    }

    public func isSelectedBoardSizeFilter(_ sizeFilter: GameHistoryBoardSizeFilter) -> Bool {
        selectedBoardSizeFilter == sizeFilter
    }

    public func isSelectedSortOrder(_ order: GameHistorySortOrder) -> Bool {
        selectedSortOrder == order
    }

    public func isSelectedHighestTileBreakdownSort(_ sort: GameHistoryHighestTileBreakdownSort) -> Bool {
        highestTileBreakdownSort == sort
    }

    public func entryStatusSystemImage(for entry: GameHistoryEntry) -> String {
        entry.didWin ? "trophy.fill" : "circle.fill"
    }

    public func entryStatusAccentColor(for entry: GameHistoryEntry) -> Color {
        entry.didWin ? .orange : .secondary
    }

    private func filterPillColor(isSelected: Bool) -> Color {
        isSelected ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.12)
    }

    private func filterPillTextColor(isSelected: Bool) -> Color {
        isSelected ? Color.accentColor : Color.secondary
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.accentColor)
                    .accessibilityHidden(true)
                Text("Recent Games")
                    .font(.headline)
                Spacer()
                Text(historyCountBadgeText)
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.secondary.opacity(0.14))
                    .foregroundColor(.secondary)
                    .clipShape(Capsule())
                    .accessibilityHidden(true)
            }
            if onSelectFilter != nil {
                HStack(spacing: 6) {
                    ForEach(GameHistoryFilter.allCases, id: \.self) { filter in
                        let isSelected = isSelectedFilter(filter)
                        Button(filter.displayName) {
                            selectFilter(filter)
                        }
                        .font(isSelected ? .caption.weight(.semibold) : .caption)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(filterPillColor(isSelected: isSelected))
                        .foregroundColor(filterPillTextColor(isSelected: isSelected))
                        .clipShape(Capsule())
                        .accessibilityLabel(Text("\(filter.displayName) history filter"))
                    }
                }
            }
            if onSelectBoardSizeFilter != nil {
                HStack(spacing: 6) {
                    ForEach(GameHistoryBoardSizeFilter.allCases, id: \.self) { sizeFilter in
                        let isSelected = isSelectedBoardSizeFilter(sizeFilter)
                        Button(sizeFilter.displayName) {
                            selectBoardSizeFilter(sizeFilter)
                        }
                        .font(isSelected ? .caption.weight(.semibold) : .caption)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(filterPillColor(isSelected: isSelected))
                        .foregroundColor(filterPillTextColor(isSelected: isSelected))
                        .clipShape(Capsule())
                        .accessibilityLabel(Text("\(sizeFilter.displayName) history size filter"))
                    }
                }
            }
            if shouldShowSortControls {
                HStack(spacing: 6) {
                    ForEach(GameHistorySortOrder.allCases, id: \.self) { order in
                        let isSelected = isSelectedSortOrder(order)
                        Button(order.displayName) {
                            selectSortOrder(order)
                        }
                        .font(isSelected ? .caption.weight(.semibold) : .caption)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(filterPillColor(isSelected: isSelected))
                        .foregroundColor(filterPillTextColor(isSelected: isSelected))
                        .clipShape(Capsule())
                        .accessibilityLabel(Text("\(order.displayName) history sort"))
                    }
                }
            }
            if shouldShowResetFiltersButton {
                Button("Reset Filters") {
                    resetFilters()
                }
                .font(.caption.weight(.medium))
                .foregroundColor(.accentColor)
                .accessibilityLabel(Text("Reset history filters"))
            }
            if filteredEntries.isEmpty {
                Text(emptyStateText)
                    .font(.caption)
                    .foregroundColor(.secondary)
                if let hiddenEntryCountText {
                    Text(hiddenEntryCountText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            } else {
                if let filteredSummaryText {
                    Text(filteredSummaryText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .accessibilityLabel(Text("Filtered history summary, \(filteredSummaryText)"))
                }
                if let filteredRecordText, let filteredRecordAccessibilityText {
                    Text(filteredRecordText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .accessibilityLabel(Text("Filtered record, \(filteredRecordAccessibilityText)"))
                }
                if let filteredScoreRangeText, let filteredScoreRangeAccessibilityText {
                    Text(filteredScoreRangeText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .accessibilityLabel(Text(filteredScoreRangeAccessibilityText))
                }
                if shouldShowModeBreakdown,
                   let filteredModeBreakdownText,
                   let filteredModeBreakdownAccessibilityText {
                    Text(filteredModeBreakdownText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .accessibilityLabel(Text(filteredModeBreakdownAccessibilityText))
                }
                if shouldShowBoardSizeBreakdown,
                   let filteredBoardSizeBreakdownText,
                   let filteredBoardSizeBreakdownAccessibilityText {
                    Text(filteredBoardSizeBreakdownText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .accessibilityLabel(Text(filteredBoardSizeBreakdownAccessibilityText))
                }
                if let filteredAverageComboText, let filteredAverageComboAccessibilityText {
                    Text(filteredAverageComboText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .accessibilityLabel(Text(filteredAverageComboAccessibilityText))
                }
                if let filteredHighestTileBreakdownText, let filteredHighestTileBreakdownAccessibilityText {
                    Text(filteredHighestTileBreakdownText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .accessibilityLabel(Text(filteredHighestTileBreakdownAccessibilityText))
                }
                if shouldShowHighestTileBreakdownSortControls {
                    HStack(spacing: 6) {
                        ForEach(GameHistoryHighestTileBreakdownSort.allCases, id: \.self) { sort in
                            let isSelected = isSelectedHighestTileBreakdownSort(sort)
                            Button(sort.displayName) {
                                selectHighestTileBreakdownSort(sort)
                            }
                            .font(isSelected ? .caption.weight(.semibold) : .caption)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(filterPillColor(isSelected: isSelected))
                            .foregroundColor(filterPillTextColor(isSelected: isSelected))
                            .clipShape(Capsule())
                            .accessibilityLabel(Text(highestTileBreakdownSortButtonAccessibilityLabel(for: sort)))
                        }
                    }
                }
                if shouldShowHighestTileBreakdownToggleButton,
                   let highestTileBreakdownToggleTitle,
                   let highestTileBreakdownToggleAccessibilityLabel {
                    Button(highestTileBreakdownToggleTitle) {
                        toggleHighestTileBreakdownExpanded()
                    }
                    .font(.caption.weight(.medium))
                    .foregroundColor(.accentColor)
                    .accessibilityLabel(Text(highestTileBreakdownToggleAccessibilityLabel))
                }
                if shouldShowShareSummaryButton {
                    Button(shareButtonTitle) {
                        triggerShareSummary()
                    }
                    .font(.caption.weight(.medium))
                    .foregroundColor(.accentColor)
                    .accessibilityLabel(Text(shareButtonAccessibilityLabel))
                }
                ForEach(filteredEntries) { entry in
                    HStack(spacing: 6) {
                        Image(systemName: entryStatusSystemImage(for: entry))
                            .font(entry.didWin ? .caption2 : .system(size: 6))
                            .foregroundColor(entryStatusAccentColor(for: entry))
                            .accessibilityHidden(true)
                        Text(entry.summaryLine)
                            .font(.caption)
                    }
                }
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.secondary.opacity(0.2), lineWidth: 1)
        )
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(accessibilitySummary))
    }
}
#endif
