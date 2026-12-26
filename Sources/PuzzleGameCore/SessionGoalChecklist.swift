import Foundation

public enum SessionGoalItemID: String, CaseIterable, Codable, Equatable, Sendable {
    case makeFirstMerge
    case reachTile64
    case completeCleanStreak5

    public var title: String {
        switch self {
        case .makeFirstMerge:
            return "Make your first merge"
        case .reachTile64:
            return "Reach tile 64"
        case .completeCleanStreak5:
            return "Play 5 clean moves"
        }
    }
}

public struct SessionGoalChecklistSnapshot: Codable, Equatable, Sendable {
    public let completedItems: [SessionGoalItemID]

    public init(completedItems: [SessionGoalItemID] = []) {
        let ordered = SessionGoalItemID.allCases
        let unique = Set(completedItems)
        self.completedItems = ordered.filter { unique.contains($0) }
    }

    public var totalCount: Int {
        SessionGoalItemID.allCases.count
    }

    public var completedCount: Int {
        completedItems.count
    }

    public var progressFraction: Double {
        guard totalCount > 0 else { return 0 }
        return Double(completedCount) / Double(totalCount)
    }

    public var isAllComplete: Bool {
        completedCount == totalCount
    }

    public func isCompleted(_ item: SessionGoalItemID) -> Bool {
        completedItems.contains(item)
    }
}

public enum SessionGoalChecklistError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Session goal checklist could not be loaded."
        case .saveFailed:
            return "Session goal checklist could not be saved."
        }
    }
}

public protocol SessionGoalChecklistStore {
    func load() throws -> SessionGoalChecklistSnapshot
    func save(_ snapshot: SessionGoalChecklistSnapshot) throws
    func clear()
}

public final class InMemorySessionGoalChecklistStore: SessionGoalChecklistStore {
    private var snapshot: SessionGoalChecklistSnapshot

    public init(initialSnapshot: SessionGoalChecklistSnapshot = SessionGoalChecklistSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> SessionGoalChecklistSnapshot {
        snapshot
    }

    public func save(_ snapshot: SessionGoalChecklistSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = SessionGoalChecklistSnapshot()
    }
}

public final class UserDefaultsSessionGoalChecklistStore: SessionGoalChecklistStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.session_goal_checklist.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> SessionGoalChecklistSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return SessionGoalChecklistSnapshot()
        }
        do {
            return try decoder.decode(SessionGoalChecklistSnapshot.self, from: data)
        } catch {
            throw SessionGoalChecklistError.corruptedData
        }
    }

    public func save(_ snapshot: SessionGoalChecklistSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw SessionGoalChecklistError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class SessionGoalChecklistController {
    private let store: SessionGoalChecklistStore
    public private(set) var snapshot: SessionGoalChecklistSnapshot
    public private(set) var lastError: SessionGoalChecklistError?

    public init(store: SessionGoalChecklistStore = InMemorySessionGoalChecklistStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as SessionGoalChecklistError {
            self.snapshot = SessionGoalChecklistSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = SessionGoalChecklistSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func markCompleted(_ item: SessionGoalItemID) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard !snapshot.isCompleted(item) else {
            lastError = nil
            return false
        }
        let updated = SessionGoalChecklistSnapshot(completedItems: snapshot.completedItems + [item])
        return persist(updated)
    }

    @discardableResult
    public func toggle(_ item: SessionGoalItemID) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let nextItems: [SessionGoalItemID]
        if snapshot.isCompleted(item) {
            nextItems = snapshot.completedItems.filter { $0 != item }
        } else {
            nextItems = snapshot.completedItems + [item]
        }
        return persist(SessionGoalChecklistSnapshot(completedItems: nextItems))
    }

    public func reset() {
        store.clear()
        snapshot = SessionGoalChecklistSnapshot()
        lastError = nil
    }

    private func persist(_ updated: SessionGoalChecklistSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as SessionGoalChecklistError {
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

public enum SessionGoalChecklistVisualState: String, Equatable, Sendable {
    case empty
    case inProgress
    case complete
}

@available(macOS 11.0, iOS 14.0, *)
public struct SessionGoalChecklistCardView: View {
    public let snapshot: SessionGoalChecklistSnapshot

    public init(snapshot: SessionGoalChecklistSnapshot) {
        self.snapshot = snapshot
    }

    public var visualState: SessionGoalChecklistVisualState {
        if snapshot.isAllComplete {
            return .complete
        }
        return snapshot.completedCount == 0 ? .empty : .inProgress
    }

    public var completionBadgeTitle: String? {
        snapshot.isAllComplete ? "All done" : nil
    }

    public var accessibilitySummary: String {
        if snapshot.isAllComplete {
            return "All \(snapshot.totalCount) session goals completed"
        }
        return "Session goals: \(snapshot.completedCount) of \(snapshot.totalCount) completed"
    }

    public var accessibilityHintText: String {
        if snapshot.isAllComplete {
            return "All goals for this session are complete. Start a new game to reset."
        }
        let remaining = snapshot.totalCount - snapshot.completedCount
        return "\(remaining) remaining for this session."
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text("Session Goals")
                    .font(.caption.weight(.semibold))
                if let completionBadgeTitle {
                    HStack(spacing: 3) {
                        Image(systemName: "checkmark.seal.fill")
                        Text(completionBadgeTitle)
                    }
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(.green)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.green.opacity(0.14))
                    .clipShape(Capsule())
                }
                Spacer()
                Text("\(snapshot.completedCount)/\(snapshot.totalCount)")
                    .font(.caption2.monospacedDigit())
                    .foregroundColor(snapshot.isAllComplete ? .green : .secondary)
            }
            ProgressView(value: snapshot.progressFraction)
                .accentColor(snapshot.isAllComplete ? .green : .accentColor)
            ForEach(SessionGoalItemID.allCases, id: \.self) { item in
                HStack(spacing: 6) {
                    Image(systemName: snapshot.isCompleted(item) ? "checkmark.circle.fill" : "circle")
                        .font(.caption2)
                        .foregroundColor(snapshot.isCompleted(item) ? .green : .secondary)
                    Text(item.title)
                        .font(.caption2)
                        .foregroundColor(snapshot.isCompleted(item) ? .primary : .secondary)
                }
            }
        }
        .padding(12)
        .background(snapshot.isAllComplete ? Color.green.opacity(0.08) : Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
        .accessibilityHint(Text(accessibilityHintText))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct SessionGoalChecklistErrorBannerView: View {
    public let error: SessionGoalChecklistError
    public let onReset: (() -> Void)?

    public init(error: SessionGoalChecklistError, onReset: (() -> Void)? = nil) {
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
        .accessibilityHint(Text("Activate Reset to clear corrupted session goal checklist data."))
    }
}
#endif
