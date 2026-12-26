import Foundation

public struct MilestoneCelebrationSnapshot: Codable, Equatable, Sendable {
    public let shownMilestones: [Int]
    public let activeMilestone: Int?
    public let pendingMilestones: [Int]

    private enum CodingKeys: String, CodingKey {
        case shownMilestones
        case activeMilestone
        case pendingMilestones
    }

    public init(
        shownMilestones: [Int] = [],
        activeMilestone: Int? = nil,
        pendingMilestones: [Int] = []
    ) {
        self.shownMilestones = Array(Set(shownMilestones)).sorted()
        var seen = Set<Int>()
        let normalizedPending = pendingMilestones.filter { milestone in
            milestone >= 2 && milestone != activeMilestone && seen.insert(milestone).inserted
        }
        if let activeMilestone {
            self.activeMilestone = activeMilestone
            self.pendingMilestones = normalizedPending
        } else if let promoted = normalizedPending.first {
            self.activeMilestone = promoted
            self.pendingMilestones = Array(normalizedPending.dropFirst())
        } else {
            self.activeMilestone = nil
            self.pendingMilestones = []
        }
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let shown = try container.decode([Int].self, forKey: .shownMilestones)
        let active = try container.decodeIfPresent(Int.self, forKey: .activeMilestone)
        let pending = try container.decodeIfPresent([Int].self, forKey: .pendingMilestones) ?? []
        self.init(shownMilestones: shown, activeMilestone: active, pendingMilestones: pending)
    }

    public var isVisible: Bool {
        activeMilestone != nil
    }

    public var pendingCount: Int {
        pendingMilestones.count
    }

    public func hasCelebrated(_ milestone: Int) -> Bool {
        shownMilestones.contains(milestone)
    }
}

public enum MilestoneCelebrationError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidMilestone

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Milestone celebration history could not be loaded."
        case .saveFailed:
            return "Milestone celebration history could not be saved."
        case .invalidMilestone:
            return "Milestone tile value must be at least 2."
        }
    }
}

public protocol MilestoneCelebrationStore {
    func load() throws -> MilestoneCelebrationSnapshot
    func save(_ snapshot: MilestoneCelebrationSnapshot) throws
    func clear()
}

public final class InMemoryMilestoneCelebrationStore: MilestoneCelebrationStore {
    private var snapshot: MilestoneCelebrationSnapshot

    public init(initialSnapshot: MilestoneCelebrationSnapshot = MilestoneCelebrationSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> MilestoneCelebrationSnapshot {
        snapshot
    }

    public func save(_ snapshot: MilestoneCelebrationSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = MilestoneCelebrationSnapshot()
    }
}

public final class UserDefaultsMilestoneCelebrationStore: MilestoneCelebrationStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.milestone_celebration.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> MilestoneCelebrationSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return MilestoneCelebrationSnapshot()
        }
        do {
            return try decoder.decode(MilestoneCelebrationSnapshot.self, from: data)
        } catch {
            throw MilestoneCelebrationError.corruptedData
        }
    }

    public func save(_ snapshot: MilestoneCelebrationSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw MilestoneCelebrationError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class MilestoneCelebrationController {
    private let store: MilestoneCelebrationStore
    public private(set) var snapshot: MilestoneCelebrationSnapshot
    public private(set) var lastError: MilestoneCelebrationError?

    public init(store: MilestoneCelebrationStore = InMemoryMilestoneCelebrationStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as MilestoneCelebrationError {
            self.snapshot = MilestoneCelebrationSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = MilestoneCelebrationSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func triggerIfNew(milestone: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard milestone >= 2 else {
            lastError = .invalidMilestone
            return false
        }
        guard !snapshot.hasCelebrated(milestone) else {
            lastError = nil
            return false
        }
        let nextActive: Int
        let nextPending: [Int]
        if let currentActive = snapshot.activeMilestone {
            nextActive = currentActive
            nextPending = snapshot.pendingMilestones + [milestone]
        } else {
            nextActive = milestone
            nextPending = snapshot.pendingMilestones
        }
        let updated = MilestoneCelebrationSnapshot(
            shownMilestones: snapshot.shownMilestones + [milestone],
            activeMilestone: nextActive,
            pendingMilestones: nextPending
        )
        return persist(updated)
    }

    @discardableResult
    public func dismissActive() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.activeMilestone != nil else {
            lastError = nil
            return false
        }
        let nextActive = snapshot.pendingMilestones.first
        let remaining = Array(snapshot.pendingMilestones.dropFirst())
        let updated = MilestoneCelebrationSnapshot(
            shownMilestones: snapshot.shownMilestones,
            activeMilestone: nextActive,
            pendingMilestones: remaining
        )
        return persist(updated)
    }

    public func reset() {
        store.clear()
        snapshot = MilestoneCelebrationSnapshot()
        lastError = nil
    }

    private func persist(_ updated: MilestoneCelebrationSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as MilestoneCelebrationError {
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

public enum MilestoneCelebrationVisualState: String, Equatable, Sendable {
    case hidden
    case celebrating
}

@available(macOS 11.0, iOS 14.0, *)
public struct MilestoneCelebrationBannerView: View {
    public let snapshot: MilestoneCelebrationSnapshot
    public let onDismiss: (() -> Void)?

    public init(snapshot: MilestoneCelebrationSnapshot, onDismiss: (() -> Void)? = nil) {
        self.snapshot = snapshot
        self.onDismiss = onDismiss
    }

    public var visualState: MilestoneCelebrationVisualState {
        snapshot.isVisible ? .celebrating : .hidden
    }

    public var accessibilitySummary: String {
        guard let milestone = snapshot.activeMilestone else {
            return "No active milestone celebration"
        }
        if snapshot.pendingCount > 0 {
            return "Milestone reached: tile \(milestone), \(snapshot.pendingCount) more waiting"
        }
        return "Milestone reached: tile \(milestone)"
    }

    public var accessibilityHintText: String {
        guard visualState == .celebrating else {
            return "Reach a new milestone tile to trigger a celebration."
        }
        if snapshot.pendingCount > 0 {
            return "Activate Dismiss to show the next queued milestone celebration."
        }
        return "Activate Dismiss to close this celebration banner."
    }

    public var body: some View {
        if let milestone = snapshot.activeMilestone {
            HStack(spacing: 10) {
                Image(systemName: "sparkles")
                    .foregroundColor(.yellow)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Milestone Reached")
                        .font(.caption.weight(.semibold))
                    if snapshot.pendingCount > 0 {
                        Text("Unlocked tile \(milestone) (+\(snapshot.pendingCount) waiting)")
                            .font(.caption2.monospacedDigit())
                            .foregroundColor(.secondary)
                    } else {
                        Text("Unlocked tile \(milestone)")
                            .font(.caption2.monospacedDigit())
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
                if let onDismiss {
                    Button("Dismiss", action: onDismiss)
                        .font(.caption2.weight(.semibold))
                }
            }
            .padding(12)
            .background(Color.yellow.opacity(0.14))
            .cornerRadius(10)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(Text(accessibilitySummary))
            .accessibilityHint(Text(accessibilityHintText))
        }
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct MilestoneCelebrationErrorBannerView: View {
    public let error: MilestoneCelebrationError
    public let onReset: (() -> Void)?

    public init(error: MilestoneCelebrationError, onReset: (() -> Void)? = nil) {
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
        .accessibilityHint(Text("Activate Reset to clear corrupted milestone celebration history."))
    }
}
#endif
