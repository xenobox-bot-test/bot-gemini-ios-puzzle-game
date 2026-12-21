import Foundation

public struct DailyChallengeCompletion: Codable, Equatable, Sendable {
    public let dateIdentifier: String
    public let bestScore: Int
    public let highestTile: Int

    public init(dateIdentifier: String, bestScore: Int, highestTile: Int) {
        self.dateIdentifier = dateIdentifier
        self.bestScore = bestScore
        self.highestTile = highestTile
    }
}

public struct DailyChallengeStats: Codable, Equatable, Sendable {
    public private(set) var completions: [String: DailyChallengeCompletion]
    public private(set) var currentStreak: Int
    public private(set) var longestStreak: Int

    public var totalCompletedDays: Int {
        completions.count
    }

    public var highestDailyScore: Int {
        completions.values.map(\.bestScore).max() ?? 0
    }

    public init(completions: [String: DailyChallengeCompletion] = [:]) {
        self.completions = completions
        let streaks = Self.computeStreaks(from: completions.keys)
        self.currentStreak = streaks.current
        self.longestStreak = streaks.longest
    }

    public mutating func recordCompletion(for seed: DailyChallengeSeed, score: Int, highestTile: Int) {
        let clampedScore = max(0, score)
        let clampedTile = max(0, highestTile)
        let identifier = seed.dateIdentifier
        if let existing = completions[identifier] {
            completions[identifier] = DailyChallengeCompletion(
                dateIdentifier: identifier,
                bestScore: max(existing.bestScore, clampedScore),
                highestTile: max(existing.highestTile, clampedTile)
            )
        } else {
            completions[identifier] = DailyChallengeCompletion(
                dateIdentifier: identifier,
                bestScore: clampedScore,
                highestTile: clampedTile
            )
        }
        let streaks = Self.computeStreaks(from: completions.keys)
        currentStreak = streaks.current
        longestStreak = streaks.longest
    }

    public func completion(for seed: DailyChallengeSeed) -> DailyChallengeCompletion? {
        completions[seed.dateIdentifier]
    }

    public func isCompleted(for seed: DailyChallengeSeed) -> Bool {
        completions[seed.dateIdentifier] != nil
    }

    public func activeStreak(asOf seed: DailyChallengeSeed) -> Int {
        guard currentStreak > 0, let latestIdentifier = completions.keys.max() else {
            return 0
        }
        guard let latestDay = Self.dayIndex(from: latestIdentifier),
              let referenceDay = Self.dayIndex(from: seed.dateIdentifier) else {
            return 0
        }
        let gap = referenceDay - latestDay
        return (gap == 0 || gap == 1) ? currentStreak : 0
    }

    private static func computeStreaks<S: Sequence>(from identifiers: S) -> (current: Int, longest: Int) where S.Element == String {
        let days = identifiers.compactMap(dayIndex(from:)).sorted()
        guard !days.isEmpty else {
            return (0, 0)
        }

        var longest = 1
        var run = 1
        for index in 1..<days.count {
            if days[index] == days[index - 1] + 1 {
                run += 1
            } else if days[index] > days[index - 1] + 1 {
                run = 1
            }
            if run > longest {
                longest = run
            }
        }
        return (run, longest)
    }

    private static func dayIndex(from identifier: String) -> Int? {
        let parts = identifier.split(separator: "-")
        guard parts.count == 3,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              let day = Int(parts[2]) else {
            return nil
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let components = DateComponents(year: year, month: month, day: day)
        guard let date = calendar.date(from: components) else {
            return nil
        }
        return Int(floor(date.timeIntervalSince1970 / 86_400))
    }
}
