import Foundation

public final class DailyChallengeStatsController {
    private let store: DailyChallengeStatsStore
    public private(set) var stats: DailyChallengeStats
    public private(set) var lastRestoreError: DailyChallengeStatsPersistenceError?
    public private(set) var lastSaveError: Error?

    public init(store: DailyChallengeStatsStore) {
        self.store = store
        do {
            self.stats = try store.load() ?? DailyChallengeStats()
            self.lastRestoreError = nil
        } catch let error as DailyChallengeStatsPersistenceError {
            self.stats = DailyChallengeStats()
            self.lastRestoreError = error
        } catch {
            self.stats = DailyChallengeStats()
            self.lastRestoreError = .corruptedData
        }
        self.lastSaveError = nil
    }

    @discardableResult
    public func recordCompletion(
        for seed: DailyChallengeSeed,
        score: Int,
        highestTile: Int
    ) -> DailyChallengeStats {
        stats.recordCompletion(for: seed, score: score, highestTile: highestTile)
        persistCurrentStats()
        return stats
    }

    public func badgeSummary(asOf seed: DailyChallengeSeed) -> DailyChallengeBadgeSummary {
        DailyChallengeBadgeSummary.from(stats: stats, asOf: seed)
    }

    public func reset() {
        stats = DailyChallengeStats()
        do {
            try store.clear()
            lastSaveError = nil
        } catch {
            lastSaveError = error
        }
    }

    private func persistCurrentStats() {
        do {
            try store.save(stats)
            lastSaveError = nil
        } catch {
            lastSaveError = error
        }
    }
}
