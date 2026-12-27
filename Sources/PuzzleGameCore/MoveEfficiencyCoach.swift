import Foundation

public enum MoveEfficiencyTier: String, Codable, CaseIterable, Equatable, Sendable {
    case warmingUp
    case steady
    case sharp
    case master

    public var label: String {
        switch self {
        case .warmingUp:
            return "Warming Up"
        case .steady:
            return "Steady"
        case .sharp:
            return "Sharp"
        case .master:
            return "Master"
        }
    }
}

public struct MoveEfficiencyCoachSnapshot: Codable, Equatable, Sendable {
    public static let allowedTargetPercents: [Int] = [40, 55, 70, 85]

    public let targetPercent: Int
    public let bestPercent: Int
    public let lastRunPercent: Int
    public let runsEvaluated: Int
    public let targetHitsCount: Int

    public init(
        targetPercent: Int = 55,
        bestPercent: Int = 0,
        lastRunPercent: Int = 0,
        runsEvaluated: Int = 0,
        targetHitsCount: Int = 0
    ) {
        self.targetPercent = Self.allowedTargetPercents.contains(targetPercent) ? targetPercent : 55
        self.bestPercent = min(100, max(0, bestPercent))
        self.lastRunPercent = min(100, max(0, lastRunPercent))
        self.runsEvaluated = max(0, runsEvaluated)
        self.targetHitsCount = max(0, targetHitsCount)
    }

    public var currentTier: MoveEfficiencyTier {
        if bestPercent >= 85 {
            return .master
        }
        if bestPercent >= 70 {
            return .sharp
        }
        if bestPercent >= 50 {
            return .steady
        }
        return .warmingUp
    }

    public var statusLabel: String {
        runsEvaluated == 0
            ? "Target \(targetPercent)% · no runs yet"
            : "\(currentTier.label) · best \(bestPercent)% / target \(targetPercent)%"
    }
}

public enum MoveEfficiencyCoachError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidTarget
    case invalidRunMetrics

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Move efficiency coach data could not be loaded."
        case .saveFailed:
            return "Move efficiency coach data could not be saved."
        case .invalidTarget:
            return "Selected efficiency target is not supported."
        case .invalidRunMetrics:
            return "Moves must be positive and merges must be between zero and moves."
        }
    }
}

public protocol MoveEfficiencyCoachStore: AnyObject {
    func load() throws -> MoveEfficiencyCoachSnapshot
    func save(_ snapshot: MoveEfficiencyCoachSnapshot) throws
    func clear()
}

public final class InMemoryMoveEfficiencyCoachStore: MoveEfficiencyCoachStore {
    private var snapshot: MoveEfficiencyCoachSnapshot

    public init(initialSnapshot: MoveEfficiencyCoachSnapshot = MoveEfficiencyCoachSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> MoveEfficiencyCoachSnapshot {
        snapshot
    }

    public func save(_ snapshot: MoveEfficiencyCoachSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = MoveEfficiencyCoachSnapshot()
    }
}

public final class UserDefaultsMoveEfficiencyCoachStore: MoveEfficiencyCoachStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.move_efficiency_coach.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> MoveEfficiencyCoachSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return MoveEfficiencyCoachSnapshot()
        }
        guard let rawObject = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rawTarget = rawObject["targetPercent"] as? Int,
              MoveEfficiencyCoachSnapshot.allowedTargetPercents.contains(rawTarget) else {
            throw MoveEfficiencyCoachError.corruptedData
        }
        do {
            return try decoder.decode(MoveEfficiencyCoachSnapshot.self, from: data)
        } catch {
            throw MoveEfficiencyCoachError.corruptedData
        }
    }

    public func save(_ snapshot: MoveEfficiencyCoachSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw MoveEfficiencyCoachError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class MoveEfficiencyCoachController {
    private let store: MoveEfficiencyCoachStore
    public private(set) var snapshot: MoveEfficiencyCoachSnapshot
    public private(set) var lastError: MoveEfficiencyCoachError?

    public init(store: MoveEfficiencyCoachStore = InMemoryMoveEfficiencyCoachStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as MoveEfficiencyCoachError {
            self.snapshot = MoveEfficiencyCoachSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = MoveEfficiencyCoachSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectTargetPercent(_ percent: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard MoveEfficiencyCoachSnapshot.allowedTargetPercents.contains(percent) else {
            lastError = .invalidTarget
            return false
        }
        guard snapshot.targetPercent != percent else {
            return false
        }
        return persist(MoveEfficiencyCoachSnapshot(
            targetPercent: percent,
            bestPercent: snapshot.bestPercent,
            lastRunPercent: snapshot.lastRunPercent,
            runsEvaluated: snapshot.runsEvaluated,
            targetHitsCount: snapshot.targetHitsCount
        ))
    }

    @discardableResult
    public func recordRun(moves: Int, merges: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard moves > 0, merges >= 0, merges <= moves else {
            lastError = .invalidRunMetrics
            return false
        }
        let runPercent = Int((Double(merges) / Double(moves) * 100.0).rounded())
        let hitTarget = runPercent >= snapshot.targetPercent
        return persist(MoveEfficiencyCoachSnapshot(
            targetPercent: snapshot.targetPercent,
            bestPercent: max(snapshot.bestPercent, runPercent),
            lastRunPercent: runPercent,
            runsEvaluated: snapshot.runsEvaluated + 1,
            targetHitsCount: snapshot.targetHitsCount + (hitTarget ? 1 : 0)
        ))
    }

    public func reset() {
        store.clear()
        snapshot = MoveEfficiencyCoachSnapshot()
        lastError = nil
    }

    private func persist(_ updated: MoveEfficiencyCoachSnapshot) -> Bool {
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
        } catch let error as MoveEfficiencyCoachError {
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

@available(macOS 11.0, iOS 14.0, *)
public struct MoveEfficiencyCoachCardView: View {
    public let snapshot: MoveEfficiencyCoachSnapshot
    public let onSelectTarget: ((Int) -> Void)?

    public init(snapshot: MoveEfficiencyCoachSnapshot, onSelectTarget: ((Int) -> Void)? = nil) {
        self.snapshot = snapshot
        self.onSelectTarget = onSelectTarget
    }

    public var accessibilitySummary: String {
        snapshot.runsEvaluated == 0
            ? "Move efficiency coach target \(snapshot.targetPercent) percent, no runs evaluated"
            : "Move efficiency \(snapshot.currentTier.label), best \(snapshot.bestPercent) percent, target \(snapshot.targetPercent) percent, hit \(snapshot.targetHitsCount) times"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Move Efficiency Coach")
                .font(.headline)
            Text(snapshot.statusLabel)
                .font(.subheadline)
            if let onSelectTarget {
                HStack(spacing: 6) {
                    ForEach(MoveEfficiencyCoachSnapshot.allowedTargetPercents, id: \.self) { percent in
                        Button("\(percent)%") {
                            onSelectTarget(percent)
                        }
                        .accessibilityLabel("Set move efficiency target to \(percent) percent")
                    }
                }
            }
        }
        .padding(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct MoveEfficiencyCoachErrorBannerView: View {
    public let error: MoveEfficiencyCoachError
    public let onReset: () -> Void

    public init(error: MoveEfficiencyCoachError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .accessibilityLabel("Reset move efficiency coach")
        }
        .padding(10)
    }
}
#endif
