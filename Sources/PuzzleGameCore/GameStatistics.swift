import Foundation

public struct GameStatisticsSnapshot: Equatable, Codable, Sendable {
    public private(set) var totalGamesPlayed: Int
    public private(set) var totalWins: Int
    public private(set) var bestScore: Int
    public private(set) var highestTile: Int
    public private(set) var bestCombo: Int
    public private(set) var dailyCompletions: Int

    public init(
        totalGamesPlayed: Int = 0,
        totalWins: Int = 0,
        bestScore: Int = 0,
        highestTile: Int = 0,
        bestCombo: Int = 0,
        dailyCompletions: Int = 0
    ) {
        self.totalGamesPlayed = max(0, totalGamesPlayed)
        self.totalWins = max(0, min(totalWins, self.totalGamesPlayed))
        self.bestScore = max(0, bestScore)
        self.highestTile = max(0, highestTile)
        self.bestCombo = max(0, bestCombo)
        self.dailyCompletions = max(0, dailyCompletions)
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

    public mutating func apply(_ input: GameStatisticsRecordInput) {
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
    }
}

public struct GameStatisticsRecordInput: Equatable, Sendable {
    public let score: Int
    public let highestTile: Int
    public let bestCombo: Int
    public let didWin: Bool
    public let isDailyChallenge: Bool

    public init(
        score: Int,
        highestTile: Int,
        bestCombo: Int = 0,
        didWin: Bool,
        isDailyChallenge: Bool = false
    ) {
        self.score = max(0, score)
        self.highestTile = max(0, highestTile)
        self.bestCombo = max(0, bestCombo)
        self.didWin = didWin
        self.isDailyChallenge = isDailyChallenge
    }
}

public struct GameStatisticsTracker: Equatable, Sendable {
    public private(set) var snapshot: GameStatisticsSnapshot

    public init(snapshot: GameStatisticsSnapshot = GameStatisticsSnapshot()) {
        self.snapshot = snapshot
    }

    public mutating func recordGame(_ input: GameStatisticsRecordInput) {
        snapshot.apply(input)
    }

    public mutating func reset() {
        snapshot = GameStatisticsSnapshot()
    }

    public var summaryText: String {
        "\(snapshot.totalGamesPlayed) Games · \(snapshot.winPercentage)% Win Rate · Best \(snapshot.bestScore)"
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

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Statistics")
                .font(.headline)
            ForEach(Array(metricRows.enumerated()), id: \.offset) { _, row in
                HStack {
                    Text(row.label)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(row.value)
                        .font(.subheadline)
                }
            }
        }
        .padding()
    }
}
#endif
