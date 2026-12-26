import Foundation

public enum WarmupDrillStep: String, Codable, CaseIterable, Equatable, Sendable {
    case mergeCombo
    case cleanCorner
    case scoreSprint

    public var displayName: String {
        switch self {
        case .mergeCombo:
            return "Merge Combo"
        case .cleanCorner:
            return "Clean Corner"
        case .scoreSprint:
            return "Score Sprint"
        }
    }
}

public struct WarmupDrillSnapshot: Codable, Equatable, Sendable {
    public let completedSteps: Set<WarmupDrillStep>
    public let activeDateIdentifier: String
    public let totalWarmupsCompleted: Int

    public init(
        completedSteps: Set<WarmupDrillStep> = [],
        activeDateIdentifier: String = "",
        totalWarmupsCompleted: Int = 0
    ) {
        self.completedSteps = completedSteps
        self.activeDateIdentifier = activeDateIdentifier
        self.totalWarmupsCompleted = max(0, totalWarmupsCompleted)
    }

    public var isDailyComplete: Bool {
        completedSteps.count == WarmupDrillStep.allCases.count
    }

    public var completionFraction: Double {
        guard !WarmupDrillStep.allCases.isEmpty else { return 0 }
        return Double(completedSteps.count) / Double(WarmupDrillStep.allCases.count)
    }
}

public enum WarmupDrillError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case emptyDateIdentifier

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Warmup drill progress could not be loaded."
        case .saveFailed:
            return "Warmup drill progress could not be saved."
        case .emptyDateIdentifier:
            return "Date identifier is required to track warmup progress."
        }
    }
}

public protocol WarmupDrillStore {
    func load() throws -> WarmupDrillSnapshot
    func save(_ snapshot: WarmupDrillSnapshot) throws
    func clear()
}

public final class InMemoryWarmupDrillStore: WarmupDrillStore {
    private var snapshot: WarmupDrillSnapshot

    public init(initialSnapshot: WarmupDrillSnapshot = WarmupDrillSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> WarmupDrillSnapshot {
        snapshot
    }

    public func save(_ snapshot: WarmupDrillSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = WarmupDrillSnapshot()
    }
}

public final class UserDefaultsWarmupDrillStore: WarmupDrillStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.warmup_drill.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> WarmupDrillSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return WarmupDrillSnapshot()
        }
        do {
            return try decoder.decode(WarmupDrillSnapshot.self, from: data)
        } catch {
            throw WarmupDrillError.corruptedData
        }
    }

    public func save(_ snapshot: WarmupDrillSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw WarmupDrillError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class WarmupDrillController {
    private let store: WarmupDrillStore
    public private(set) var snapshot: WarmupDrillSnapshot
    public private(set) var lastError: WarmupDrillError?

    public init(store: WarmupDrillStore = InMemoryWarmupDrillStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as WarmupDrillError {
            self.snapshot = WarmupDrillSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = WarmupDrillSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func completeStep(_ step: WarmupDrillStep, dateIdentifier: String) -> Bool {
        let trimmed = dateIdentifier.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            lastError = .emptyDateIdentifier
            return false
        }
        guard lastError != .corruptedData else {
            return false
        }
        let isSameDay = snapshot.activeDateIdentifier == trimmed
        let wasDailyComplete = isSameDay && snapshot.isDailyComplete
        var updatedSteps = isSameDay ? snapshot.completedSteps : Set<WarmupDrillStep>()
        updatedSteps.insert(step)
        let newlyComplete = !wasDailyComplete && updatedSteps.count == WarmupDrillStep.allCases.count
        let updated = WarmupDrillSnapshot(
            completedSteps: updatedSteps,
            activeDateIdentifier: trimmed,
            totalWarmupsCompleted: snapshot.totalWarmupsCompleted + (newlyComplete ? 1 : 0)
        )
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as WarmupDrillError {
            lastError = error
            return false
        } catch {
            lastError = .saveFailed
            return false
        }
    }

    public func reset() {
        store.clear()
        snapshot = WarmupDrillSnapshot()
        lastError = nil
    }
}

#if canImport(SwiftUI)
import SwiftUI

public enum WarmupDrillVisualState: String, Equatable, Sendable {
    case notStarted
    case inProgress
    case completed
}

@available(macOS 11.0, iOS 14.0, *)
public struct WarmupDrillCardView: View {
    public let snapshot: WarmupDrillSnapshot

    public init(snapshot: WarmupDrillSnapshot) {
        self.snapshot = snapshot
    }

    public var visualState: WarmupDrillVisualState {
        if snapshot.completedSteps.isEmpty {
            return .notStarted
        }
        return snapshot.isDailyComplete ? .completed : .inProgress
    }

    public var accessibilitySummary: String {
        switch visualState {
        case .notStarted:
            return "Daily warmup not started"
        case .inProgress:
            return "Daily warmup in progress, \(snapshot.completedSteps.count) of \(WarmupDrillStep.allCases.count) complete"
        case .completed:
            return "Daily warmup completed, total warmups \(snapshot.totalWarmupsCompleted)"
        }
    }

    public var accessibilityHintText: String {
        switch visualState {
        case .notStarted:
            return "Complete Merge Combo, Clean Corner, and Score Sprint to warm up."
        case .inProgress:
            return "Finish the remaining drills to complete today's warmup."
        case .completed:
            return "Today's warmup is done. Jump into a full run anytime."
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("Daily Warmup", systemImage: visualState == .completed ? "checkmark.seal.fill" : "flame")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(visualState == .completed ? .green : (visualState == .inProgress ? .orange : .secondary))
                Spacer()
                Text("\(snapshot.completedSteps.count)/\(WarmupDrillStep.allCases.count)")
                    .font(.caption2.monospacedDigit())
                    .foregroundColor(.secondary)
            }
            HStack(spacing: 8) {
                ForEach(WarmupDrillStep.allCases, id: \.self) { step in
                    Text(step.displayName)
                        .font(.caption2)
                        .foregroundColor(snapshot.completedSteps.contains(step) ? .green : .secondary)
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
public struct WarmupDrillErrorBannerView: View {
    public let error: WarmupDrillError
    public let onReset: (() -> Void)?

    public init(error: WarmupDrillError, onReset: (() -> Void)? = nil) {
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
        .accessibilityHint(Text("Activate Reset to clear corrupted warmup progress."))
    }
}
#endif
