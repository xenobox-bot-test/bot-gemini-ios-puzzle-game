import Foundation

public struct MergeChainGoalSnapshot: Codable, Equatable, Sendable {
    public static let defaultTargetChainLength: Int = 3
    public static let supportedTargets: [Int] = [2, 3, 4, 5, 6]

    public let isEnabled: Bool
    public let targetChainLength: Int
    public let bestChainInSession: Int
    public let goalsCompletedCount: Int

    public init(
        isEnabled: Bool = true,
        targetChainLength: Int = Self.defaultTargetChainLength,
        bestChainInSession: Int = 0,
        goalsCompletedCount: Int = 0
    ) {
        self.isEnabled = isEnabled
        self.targetChainLength = Self.supportedTargets.contains(targetChainLength)
            ? targetChainLength
            : Self.defaultTargetChainLength
        self.bestChainInSession = max(0, bestChainInSession)
        self.goalsCompletedCount = max(0, goalsCompletedCount)
    }

    public var isTargetMet: Bool {
        isEnabled && bestChainInSession >= targetChainLength
    }

    public var progressRatio: Double {
        guard isEnabled, targetChainLength > 0 else {
            return 0
        }
        return min(1.0, Double(bestChainInSession) / Double(targetChainLength))
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Chain goal off"
        }
        if isTargetMet {
            return "Chain \(targetChainLength)x reached"
        }
        return "Chain goal: \(bestChainInSession)/\(targetChainLength)"
    }
}

public enum MergeChainGoalError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Merge chain goal data could not be loaded."
        case .saveFailed:
            return "Merge chain goal data could not be saved."
        }
    }
}

public protocol MergeChainGoalStore {
    func load() throws -> MergeChainGoalSnapshot
    func save(_ snapshot: MergeChainGoalSnapshot) throws
    func clear()
}

public final class InMemoryMergeChainGoalStore: MergeChainGoalStore {
    private var snapshot: MergeChainGoalSnapshot

    public init(initialSnapshot: MergeChainGoalSnapshot = MergeChainGoalSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> MergeChainGoalSnapshot {
        snapshot
    }

    public func save(_ snapshot: MergeChainGoalSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = MergeChainGoalSnapshot()
    }
}

public final class UserDefaultsMergeChainGoalStore: MergeChainGoalStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private struct RawSnapshot: Decodable {
        let isEnabled: Bool
        let targetChainLength: Int
        let bestChainInSession: Int
        let goalsCompletedCount: Int
    }

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.merge_chain_goal.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> MergeChainGoalSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return MergeChainGoalSnapshot()
        }
        do {
            let raw = try decoder.decode(RawSnapshot.self, from: data)
            guard MergeChainGoalSnapshot.supportedTargets.contains(raw.targetChainLength),
                  raw.bestChainInSession >= 0,
                  raw.goalsCompletedCount >= 0 else {
                throw MergeChainGoalError.corruptedData
            }
            return MergeChainGoalSnapshot(
                isEnabled: raw.isEnabled,
                targetChainLength: raw.targetChainLength,
                bestChainInSession: raw.bestChainInSession,
                goalsCompletedCount: raw.goalsCompletedCount
            )
        } catch let error as MergeChainGoalError {
            throw error
        } catch {
            throw MergeChainGoalError.corruptedData
        }
    }

    public func save(_ snapshot: MergeChainGoalSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw MergeChainGoalError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class MergeChainGoalController {
    private let store: MergeChainGoalStore
    public private(set) var snapshot: MergeChainGoalSnapshot
    public private(set) var lastError: MergeChainGoalError?

    public init(store: MergeChainGoalStore = InMemoryMergeChainGoalStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as MergeChainGoalError {
            self.snapshot = MergeChainGoalSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = MergeChainGoalSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func setEnabled(_ isEnabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled != isEnabled else {
            return false
        }
        return persist(MergeChainGoalSnapshot(
            isEnabled: isEnabled,
            targetChainLength: snapshot.targetChainLength,
            bestChainInSession: snapshot.bestChainInSession,
            goalsCompletedCount: snapshot.goalsCompletedCount
        ))
    }

    @discardableResult
    public func setTargetChainLength(_ target: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard MergeChainGoalSnapshot.supportedTargets.contains(target),
              snapshot.targetChainLength != target else {
            return false
        }
        return persist(MergeChainGoalSnapshot(
            isEnabled: snapshot.isEnabled,
            targetChainLength: target,
            bestChainInSession: snapshot.bestChainInSession,
            goalsCompletedCount: snapshot.goalsCompletedCount
        ))
    }

    @discardableResult
    public func recordChain(_ length: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled, length > 0 else {
            return false
        }
        let updatedBest = max(snapshot.bestChainInSession, length)
        let didMeetGoal = length >= snapshot.targetChainLength
        let updatedCompleted = didMeetGoal ? snapshot.goalsCompletedCount + 1 : snapshot.goalsCompletedCount
        guard updatedBest != snapshot.bestChainInSession || updatedCompleted != snapshot.goalsCompletedCount else {
            return false
        }
        return persist(MergeChainGoalSnapshot(
            isEnabled: true,
            targetChainLength: snapshot.targetChainLength,
            bestChainInSession: updatedBest,
            goalsCompletedCount: updatedCompleted
        ))
    }

    @discardableResult
    public func resetSessionProgress() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.bestChainInSession != 0 else {
            return false
        }
        return persist(MergeChainGoalSnapshot(
            isEnabled: snapshot.isEnabled,
            targetChainLength: snapshot.targetChainLength,
            bestChainInSession: 0,
            goalsCompletedCount: snapshot.goalsCompletedCount
        ))
    }

    public func reset() {
        store.clear()
        snapshot = MergeChainGoalSnapshot()
        lastError = nil
    }

    private func persist(_ updated: MergeChainGoalSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as MergeChainGoalError {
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

public enum MergeChainGoalVisualState: String, Equatable, Sendable {
    case disabled
    case inProgress
    case completed
}

@available(macOS 11.0, iOS 14.0, *)
public struct MergeChainGoalCardView: View {
    public let snapshot: MergeChainGoalSnapshot
    public let onToggleEnabled: (() -> Void)?
    public let onSelectTarget: ((Int) -> Void)?

    public init(
        snapshot: MergeChainGoalSnapshot,
        onToggleEnabled: (() -> Void)? = nil,
        onSelectTarget: ((Int) -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onToggleEnabled = onToggleEnabled
        self.onSelectTarget = onSelectTarget
    }

    public var visualState: MergeChainGoalVisualState {
        guard snapshot.isEnabled else {
            return .disabled
        }
        return snapshot.isTargetMet ? .completed : .inProgress
    }

    public var accessibilitySummary: String {
        guard snapshot.isEnabled else {
            return "Merge chain goal is turned off."
        }
        if snapshot.isTargetMet {
            return "Merge chain goal reached at \(snapshot.targetChainLength). Completed \(snapshot.goalsCompletedCount) times."
        }
        return "Merge chain goal \(snapshot.bestChainInSession) of \(snapshot.targetChainLength). Completed \(snapshot.goalsCompletedCount) times."
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: snapshot.isTargetMet ? "flame.fill" : (snapshot.isEnabled ? "link" : "link.badge.plus"))
                    .foregroundColor(snapshot.isTargetMet ? .orange : (snapshot.isEnabled ? .accentColor : .secondary))
                Text(snapshot.statusLabel)
                    .font(.caption.weight(.semibold))
                Spacer()
                if let onToggleEnabled {
                    Button(snapshot.isEnabled ? "Off" : "On", action: onToggleEnabled)
                        .font(.caption2.weight(.semibold))
                }
            }
            if snapshot.isEnabled {
                ProgressView(value: snapshot.progressRatio)
                if let onSelectTarget {
                    HStack(spacing: 6) {
                        ForEach(MergeChainGoalSnapshot.supportedTargets, id: \.self) { target in
                            Button("\(target)x") {
                                onSelectTarget(target)
                            }
                            .font(.caption2.monospacedDigit().weight(snapshot.targetChainLength == target ? .bold : .regular))
                        }
                    }
                }
            }
        }
        .padding(10)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct MergeChainGoalErrorBannerView: View {
    public let error: MergeChainGoalError
    public let onReset: (() -> Void)?

    public init(error: MergeChainGoalError, onReset: (() -> Void)? = nil) {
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
    }
}
#endif
