import Foundation

public struct GameOverInsightEntry: Codable, Equatable, Sendable, Identifiable {
    public let id: String
    public let score: Int
    public let highestTile: Int
    public let totalMerges: Int
    public let scoreDeltaFromPrevious: Int
    public let recordedAt: Date

    public init(
        id: String = UUID().uuidString,
        score: Int,
        highestTile: Int,
        totalMerges: Int,
        scoreDeltaFromPrevious: Int,
        recordedAt: Date = Date()
    ) {
        self.id = id
        self.score = max(0, score)
        self.highestTile = max(0, highestTile)
        self.totalMerges = max(0, totalMerges)
        self.scoreDeltaFromPrevious = scoreDeltaFromPrevious
        self.recordedAt = recordedAt
    }

    public var averageScorePerMerge: Double {
        guard totalMerges > 0 else { return 0 }
        return Double(score) / Double(totalMerges)
    }

    public func goalProgress(targetTile: Int = 2048) -> Double {
        guard targetTile > 0 else { return 0 }
        return min(1.0, Double(highestTile) / Double(targetTile))
    }

    public var improvementText: String {
        if scoreDeltaFromPrevious > 0 {
            return "+\(scoreDeltaFromPrevious) vs prev"
        }
        if scoreDeltaFromPrevious < 0 {
            return "\(scoreDeltaFromPrevious) vs prev"
        }
        return "Same as prev"
    }
}

public enum GameOverInsightError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
}

public struct GameOverInsightSnapshot: Codable, Equatable, Sendable {
    public var entries: [GameOverInsightEntry]
    public var maxEntries: Int

    public init(entries: [GameOverInsightEntry] = [], maxEntries: Int = 10) {
        self.maxEntries = max(1, maxEntries)
        self.entries = Array(entries.prefix(self.maxEntries))
    }

    public var latest: GameOverInsightEntry? {
        entries.first
    }

    public var isEmpty: Bool {
        entries.isEmpty
    }
}

public protocol GameOverInsightStore {
    func load() throws -> GameOverInsightSnapshot?
    func save(_ snapshot: GameOverInsightSnapshot) throws
    func clear()
}

public final class InMemoryGameOverInsightStore: GameOverInsightStore {
    public var storedSnapshot: GameOverInsightSnapshot?
    public var shouldThrowCorrupted: Bool
    public var shouldThrowOnSave: Bool

    public init(
        storedSnapshot: GameOverInsightSnapshot? = nil,
        shouldThrowCorrupted: Bool = false,
        shouldThrowOnSave: Bool = false
    ) {
        self.storedSnapshot = storedSnapshot
        self.shouldThrowCorrupted = shouldThrowCorrupted
        self.shouldThrowOnSave = shouldThrowOnSave
    }

    public func load() throws -> GameOverInsightSnapshot? {
        if shouldThrowCorrupted {
            throw GameOverInsightError.corruptedData
        }
        return storedSnapshot
    }

    public func save(_ snapshot: GameOverInsightSnapshot) throws {
        if shouldThrowOnSave {
            throw GameOverInsightError.saveFailed
        }
        storedSnapshot = snapshot
    }

    public func clear() {
        storedSnapshot = nil
    }
}

public final class UserDefaultsGameOverInsightStore: GameOverInsightStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(userDefaults: UserDefaults = .standard, key: String = "puzzle_game.game_over_insight.v1") {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> GameOverInsightSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            return try decoder.decode(GameOverInsightSnapshot.self, from: data)
        } catch {
            throw GameOverInsightError.corruptedData
        }
    }

    public func save(_ snapshot: GameOverInsightSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw GameOverInsightError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class GameOverInsightController {
    private let store: GameOverInsightStore
    public private(set) var snapshot: GameOverInsightSnapshot
    public private(set) var lastError: GameOverInsightError?

    public init(store: GameOverInsightStore, maxEntries: Int = 10) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = GameOverInsightSnapshot(
                    entries: loaded.entries,
                    maxEntries: loaded.maxEntries
                )
            } else {
                self.snapshot = GameOverInsightSnapshot(entries: [], maxEntries: maxEntries)
            }
            self.lastError = nil
        } catch let error as GameOverInsightError {
            self.snapshot = GameOverInsightSnapshot(entries: [], maxEntries: maxEntries)
            self.lastError = error
        } catch {
            self.snapshot = GameOverInsightSnapshot(entries: [], maxEntries: maxEntries)
            self.lastError = .corruptedData
        }
    }

    public func record(score: Int, highestTile: Int, totalMerges: Int, recordedAt: Date = Date()) {
        guard lastError != .corruptedData else {
            return
        }
        let clampedScore = max(0, score)
        let delta = clampedScore - (snapshot.latest?.score ?? 0)
        let entry = GameOverInsightEntry(
            score: clampedScore,
            highestTile: highestTile,
            totalMerges: totalMerges,
            scoreDeltaFromPrevious: delta,
            recordedAt: recordedAt
        )
        var updated = snapshot.entries
        updated.insert(entry, at: 0)
        let next = GameOverInsightSnapshot(entries: updated, maxEntries: snapshot.maxEntries)
        persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = GameOverInsightSnapshot(entries: [], maxEntries: snapshot.maxEntries)
        lastError = nil
    }

    private func persist(_ next: GameOverInsightSnapshot) {
        guard lastError != .corruptedData else {
            return
        }
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
        } catch let error as GameOverInsightError {
            lastError = error
        } catch {
            lastError = .saveFailed
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct GameOverInsightSummaryCardView: View {
    public enum VisualState: Equatable, Sendable {
        case normal
        case warning
        case error
    }

    public let snapshot: GameOverInsightSnapshot
    public let error: GameOverInsightError?
    public let onReset: (() -> Void)?

    public init(
        snapshot: GameOverInsightSnapshot,
        error: GameOverInsightError? = nil,
        onReset: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.error = error
        self.onReset = onReset
    }

    public var visualState: VisualState {
        if error != nil {
            return .error
        }
        if snapshot.isEmpty {
            return .warning
        }
        return .normal
    }

    public var errorDetailText: String? {
        guard let error else { return nil }
        switch error {
        case .corruptedData:
            return "Insight history could not be loaded."
        case .saveFailed:
            return "Insight history changes could not be saved."
        }
    }

    public var hasPreviousRecord: Bool {
        snapshot.entries.count > 1
    }

    private func comparisonText(for latest: GameOverInsightEntry) -> String {
        hasPreviousRecord ? latest.improvementText : "First run"
    }

    public var headlineText: String {
        guard let latest = snapshot.latest else {
            return "No game insights yet"
        }
        return "Max \(latest.highestTile) · \(comparisonText(for: latest))"
    }

    public var goalProgressText: String? {
        guard let latest = snapshot.latest else {
            return nil
        }
        let percent = Int((latest.goalProgress(targetTile: 2048) * 100.0).rounded())
        return "Goal \(percent)%"
    }

    public var accessibilitySummary: String {
        if let error {
            switch error {
            case .corruptedData:
                return "Game over insights could not be loaded"
            case .saveFailed:
                return "Game over insight changes could not be saved"
            }
        }
        guard let latest = snapshot.latest else {
            return "No game insights yet"
        }
        let percent = Int((latest.goalProgress(targetTile: 2048) * 100.0).rounded())
        return "Max \(latest.highestTile), \(comparisonText(for: latest)), \(percent)% of 2048 goal"
    }

    public var accessibilityHint: String {
        if error != nil {
            return "Clear to reset game over insight history"
        }
        if snapshot.isEmpty {
            return "Finish a game to record insights"
        }
        return "Shows your latest score delta and progress toward 2048"
    }

    public var body: some View {
        let backgroundColor: Color
        switch visualState {
        case .error:
            backgroundColor = Color.red.opacity(0.12)
        case .warning:
            backgroundColor = Color.orange.opacity(0.10)
        case .normal:
            backgroundColor = Color.secondary.opacity(0.08)
        }
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Game Over Insights")
                    .font(.caption.weight(.semibold))
                Spacer()
                if let onReset, (!snapshot.isEmpty || error != nil) {
                    Button("Clear", action: onReset)
                        .font(.caption2.weight(.semibold))
                        .accessibilityLabel("Clear game over insights")
                }
            }
            if let errorDetailText {
                Text(errorDetailText)
                    .font(.caption2)
                    .foregroundColor(.red)
            } else {
                Text(headlineText)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                if let goalProgressText {
                    Text(goalProgressText)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(10)
        .background(backgroundColor)
        .cornerRadius(10)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityHint(accessibilityHint)
    }
}
#endif
