import Foundation

public struct DailyWinRateSnapshot: Codable, Equatable, Sendable {
    public let dateKey: String
    public let runsPlayed: Int
    public let runsWon: Int
    public let currentWinStreak: Int
    public let bestWinStreak: Int

    public init(
        dateKey: String = "",
        runsPlayed: Int = 0,
        runsWon: Int = 0,
        currentWinStreak: Int = 0,
        bestWinStreak: Int = 0
    ) {
        self.dateKey = dateKey
        let normalizedPlayed = max(0, runsPlayed)
        let normalizedWon = min(normalizedPlayed, max(0, runsWon))
        self.runsPlayed = normalizedPlayed
        self.runsWon = normalizedWon
        self.currentWinStreak = max(0, currentWinStreak)
        self.bestWinStreak = max(self.currentWinStreak, bestWinStreak)
    }

    public var winRatePercent: Int {
        guard runsPlayed > 0 else { return 0 }
        return Int((Double(runsWon) / Double(runsPlayed) * 100.0).rounded())
    }

    public var statusLabel: String {
        runsPlayed == 0
            ? "No runs today"
            : "\(runsWon)/\(runsPlayed) won (\(winRatePercent)%)"
    }
}

public enum DailyWinRateError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidDateKey

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Daily win rate data could not be loaded."
        case .saveFailed:
            return "Daily win rate data could not be saved."
        case .invalidDateKey:
            return "Date key must not be empty."
        }
    }
}

public protocol DailyWinRateStore: AnyObject {
    func load() throws -> DailyWinRateSnapshot
    func save(_ snapshot: DailyWinRateSnapshot) throws
    func clear()
}

public final class InMemoryDailyWinRateStore: DailyWinRateStore {
    private var snapshot: DailyWinRateSnapshot

    public init(initialSnapshot: DailyWinRateSnapshot = DailyWinRateSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> DailyWinRateSnapshot {
        snapshot
    }

    public func save(_ snapshot: DailyWinRateSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = DailyWinRateSnapshot()
    }
}

public final class UserDefaultsDailyWinRateStore: DailyWinRateStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.daily_win_rate_tracker.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> DailyWinRateSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return DailyWinRateSnapshot()
        }
        do {
            let decoded = try decoder.decode(DailyWinRateSnapshot.self, from: data)
            guard decoded.runsWon <= decoded.runsPlayed, decoded.currentWinStreak <= decoded.bestWinStreak else {
                throw DailyWinRateError.corruptedData
            }
            return decoded
        } catch let error as DailyWinRateError {
            throw error
        } catch {
            throw DailyWinRateError.corruptedData
        }
    }

    public func save(_ snapshot: DailyWinRateSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw DailyWinRateError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class DailyWinRateTrackerController {
    private let store: DailyWinRateStore
    public private(set) var snapshot: DailyWinRateSnapshot
    public private(set) var lastError: DailyWinRateError?

    public init(store: DailyWinRateStore = InMemoryDailyWinRateStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as DailyWinRateError {
            self.snapshot = DailyWinRateSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = DailyWinRateSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func recordRun(dateKey: String, didWin: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let trimmed = dateKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            lastError = .invalidDateKey
            return false
        }
        let isSameDay = snapshot.dateKey == trimmed
        let nextPlayed = isSameDay ? snapshot.runsPlayed + 1 : 1
        let nextWon = (isSameDay ? snapshot.runsWon : 0) + (didWin ? 1 : 0)
        let nextStreak = didWin ? snapshot.currentWinStreak + 1 : 0
        let nextBest = max(snapshot.bestWinStreak, nextStreak)
        return persist(DailyWinRateSnapshot(
            dateKey: trimmed,
            runsPlayed: nextPlayed,
            runsWon: nextWon,
            currentWinStreak: nextStreak,
            bestWinStreak: nextBest
        ))
    }

    @discardableResult
    public func startNewDay(dateKey: String) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let trimmed = dateKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            lastError = .invalidDateKey
            return false
        }
        guard snapshot.dateKey != trimmed else {
            return false
        }
        return persist(DailyWinRateSnapshot(
            dateKey: trimmed,
            runsPlayed: 0,
            runsWon: 0,
            currentWinStreak: snapshot.currentWinStreak,
            bestWinStreak: snapshot.bestWinStreak
        ))
    }

    public func reset() {
        store.clear()
        snapshot = DailyWinRateSnapshot()
        lastError = nil
    }

    private func persist(_ updated: DailyWinRateSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard updated != snapshot else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as DailyWinRateError {
            lastError = error
            return false
        } catch {
            lastError = .saveFailed
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public enum DailyWinRateVisualState: String, Equatable, Sendable {
    case idle
    case active
    case hotStreak
}

@available(macOS 11.0, iOS 14.0, *)
public struct DailyWinRateCardView: View {
    public let snapshot: DailyWinRateSnapshot

    public init(snapshot: DailyWinRateSnapshot) {
        self.snapshot = snapshot
    }

    public var visualState: DailyWinRateVisualState {
        if snapshot.currentWinStreak >= 3 {
            return .hotStreak
        }
        return snapshot.runsPlayed > 0 ? .active : .idle
    }

    public var accessibilitySummary: String {
        snapshot.runsPlayed == 0
            ? "No daily runs recorded yet"
            : "Daily win rate \(snapshot.winRatePercent) percent, \(snapshot.runsWon) wins out of \(snapshot.runsPlayed), current streak \(snapshot.currentWinStreak), best streak \(snapshot.bestWinStreak)"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Daily Win Rate")
                .font(.headline)
            Text(snapshot.statusLabel)
                .font(.subheadline)
            Text("Streak: \(snapshot.currentWinStreak) · Best: \(snapshot.bestWinStreak)")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct DailyWinRateErrorBannerView: View {
    public let error: DailyWinRateError
    public let onReset: () -> Void

    public init(error: DailyWinRateError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .accessibilityLabel("Reset daily win rate data")
        }
        .padding(10)
    }
}
#endif
