import Foundation

public enum EndlessScoreTarget: Int, Codable, CaseIterable, Equatable, Sendable {
    case tenThousand = 10_000
    case twentyFiveThousand = 25_000
    case fiftyThousand = 50_000
    case oneHundredThousand = 100_000

    public var label: String {
        switch self {
        case .tenThousand:
            return "10K"
        case .twentyFiveThousand:
            return "25K"
        case .fiftyThousand:
            return "50K"
        case .oneHundredThousand:
            return "100K"
        }
    }
}

public struct EndlessScoreGoalSnapshot: Codable, Equatable, Sendable {
    public let target: EndlessScoreTarget
    public let bestEndlessScore: Int
    public let goalsReachedCount: Int

    public init(
        target: EndlessScoreTarget = .twentyFiveThousand,
        bestEndlessScore: Int = 0,
        goalsReachedCount: Int = 0
    ) {
        self.target = target
        self.bestEndlessScore = max(0, bestEndlessScore)
        self.goalsReachedCount = max(0, goalsReachedCount)
    }

    public var isReached: Bool {
        bestEndlessScore >= target.rawValue
    }

    public var progressFraction: Double {
        guard target.rawValue > 0 else { return 0 }
        return min(1.0, max(0.0, Double(bestEndlessScore) / Double(target.rawValue)))
    }
}

public enum EndlessScoreGoalError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidScore

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Endless score goal could not be loaded."
        case .saveFailed:
            return "Endless score goal could not be saved."
        case .invalidScore:
            return "Endless score must be non-negative."
        }
    }
}

public protocol EndlessScoreGoalStore {
    func load() throws -> EndlessScoreGoalSnapshot
    func save(_ snapshot: EndlessScoreGoalSnapshot) throws
    func clear()
}

public final class InMemoryEndlessScoreGoalStore: EndlessScoreGoalStore {
    private var snapshot: EndlessScoreGoalSnapshot

    public init(initialSnapshot: EndlessScoreGoalSnapshot = EndlessScoreGoalSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> EndlessScoreGoalSnapshot {
        snapshot
    }

    public func save(_ snapshot: EndlessScoreGoalSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = EndlessScoreGoalSnapshot()
    }
}

public final class UserDefaultsEndlessScoreGoalStore: EndlessScoreGoalStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.endless_score_goal.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> EndlessScoreGoalSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return EndlessScoreGoalSnapshot()
        }
        do {
            return try decoder.decode(EndlessScoreGoalSnapshot.self, from: data)
        } catch {
            throw EndlessScoreGoalError.corruptedData
        }
    }

    public func save(_ snapshot: EndlessScoreGoalSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw EndlessScoreGoalError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class EndlessScoreGoalController {
    private let store: EndlessScoreGoalStore
    public private(set) var snapshot: EndlessScoreGoalSnapshot
    public private(set) var lastError: EndlessScoreGoalError?

    public init(store: EndlessScoreGoalStore = InMemoryEndlessScoreGoalStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as EndlessScoreGoalError {
            self.snapshot = EndlessScoreGoalSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = EndlessScoreGoalSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectTarget(_ target: EndlessScoreTarget) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.target != target else {
            return false
        }
        let updated = EndlessScoreGoalSnapshot(
            target: target,
            bestEndlessScore: snapshot.bestEndlessScore,
            goalsReachedCount: snapshot.goalsReachedCount
        )
        return persist(updated)
    }

    @discardableResult
    public func recordEndlessScore(_ score: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard score >= 0 else {
            lastError = .invalidScore
            return false
        }
        let wasReached = snapshot.isReached
        let nextBest = max(snapshot.bestEndlessScore, score)
        let newlyReached = !wasReached && nextBest >= snapshot.target.rawValue
        let updated = EndlessScoreGoalSnapshot(
            target: snapshot.target,
            bestEndlessScore: nextBest,
            goalsReachedCount: snapshot.goalsReachedCount + (newlyReached ? 1 : 0)
        )
        guard updated != snapshot else {
            return false
        }
        return persist(updated)
    }

    public func reset() {
        store.clear()
        snapshot = EndlessScoreGoalSnapshot()
        lastError = nil
    }

    private func persist(_ updated: EndlessScoreGoalSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as EndlessScoreGoalError {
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

public enum EndlessScoreGoalVisualState: String, Equatable, Sendable {
    case chasing
    case reached
}

@available(macOS 11.0, iOS 14.0, *)
public struct EndlessScoreGoalCardView: View {
    public let snapshot: EndlessScoreGoalSnapshot
    public let onSelectTarget: ((EndlessScoreTarget) -> Void)?

    public init(snapshot: EndlessScoreGoalSnapshot, onSelectTarget: ((EndlessScoreTarget) -> Void)? = nil) {
        self.snapshot = snapshot
        self.onSelectTarget = onSelectTarget
    }

    public var visualState: EndlessScoreGoalVisualState {
        snapshot.isReached ? .reached : .chasing
    }

    public var accessibilitySummary: String {
        switch visualState {
        case .chasing:
            return "Endless goal \(snapshot.target.label), best score \(snapshot.bestEndlessScore)"
        case .reached:
            return "Endless goal \(snapshot.target.label) reached, total completions \(snapshot.goalsReachedCount)"
        }
    }

    public var accessibilityHintText: String {
        visualState == .reached
            ? "Pick a higher endless target to push your best run."
            : "Continue playing in endless mode to reach your target score."
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("Endless Goal", systemImage: visualState == .reached ? "crown.fill" : "infinity")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(visualState == .reached ? .yellow : .primary)
                Spacer()
                Text("\(snapshot.bestEndlessScore)/\(snapshot.target.label)")
                    .font(.caption2.monospacedDigit())
                    .foregroundColor(.secondary)
            }
            if let onSelectTarget {
                HStack(spacing: 6) {
                    ForEach(EndlessScoreTarget.allCases, id: \.self) { option in
                        Button(option.label) {
                            onSelectTarget(option)
                        }
                        .font(.caption2.weight(option == snapshot.target ? .bold : .regular))
                    }
                }
            }
        }
        .padding(12)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
        .accessibilityHint(Text(accessibilityHintText))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct EndlessScoreGoalErrorBannerView: View {
    public let error: EndlessScoreGoalError
    public let onReset: (() -> Void)?

    public init(error: EndlessScoreGoalError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(error.userFacingMessage)
                .font(.caption)
            Spacer()
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption.weight(.semibold))
            }
        }
        .padding(10)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(error.userFacingMessage))
        .accessibilityHint(Text("Activate Reset to clear corrupted endless score goal data."))
    }
}
#endif
