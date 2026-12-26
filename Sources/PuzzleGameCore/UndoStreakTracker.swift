import Foundation

public struct UndoStreakSnapshot: Codable, Equatable, Sendable {
    public static let hotStreakThreshold = 10

    public let currentNoUndoMoves: Int
    public let bestNoUndoMoves: Int
    public let totalUndosUsed: Int

    public init(
        currentNoUndoMoves: Int = 0,
        bestNoUndoMoves: Int = 0,
        totalUndosUsed: Int = 0
    ) {
        self.currentNoUndoMoves = max(0, currentNoUndoMoves)
        self.bestNoUndoMoves = max(self.currentNoUndoMoves, max(0, bestNoUndoMoves))
        self.totalUndosUsed = max(0, totalUndosUsed)
    }

    public var isHotStreak: Bool {
        currentNoUndoMoves >= Self.hotStreakThreshold
    }
}

public enum UndoStreakError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidMoveCount

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Undo-free streak could not be loaded."
        case .saveFailed:
            return "Undo-free streak could not be saved."
        case .invalidMoveCount:
            return "Move count must be greater than zero."
        }
    }
}

public protocol UndoStreakStore {
    func load() throws -> UndoStreakSnapshot
    func save(_ snapshot: UndoStreakSnapshot) throws
    func clear()
}

public final class InMemoryUndoStreakStore: UndoStreakStore {
    private var snapshot: UndoStreakSnapshot

    public init(initialSnapshot: UndoStreakSnapshot = UndoStreakSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> UndoStreakSnapshot {
        snapshot
    }

    public func save(_ snapshot: UndoStreakSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = UndoStreakSnapshot()
    }
}

public final class UserDefaultsUndoStreakStore: UndoStreakStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.undo_streak.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> UndoStreakSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return UndoStreakSnapshot()
        }
        do {
            return try decoder.decode(UndoStreakSnapshot.self, from: data)
        } catch {
            throw UndoStreakError.corruptedData
        }
    }

    public func save(_ snapshot: UndoStreakSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw UndoStreakError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class UndoStreakController {
    private let store: UndoStreakStore
    public private(set) var snapshot: UndoStreakSnapshot
    public private(set) var lastError: UndoStreakError?

    public init(store: UndoStreakStore = InMemoryUndoStreakStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as UndoStreakError {
            self.snapshot = UndoStreakSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = UndoStreakSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func recordCleanMove(count: Int = 1) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard count > 0 else {
            lastError = .invalidMoveCount
            return false
        }
        let nextCurrent = snapshot.currentNoUndoMoves + count
        let updated = UndoStreakSnapshot(
            currentNoUndoMoves: nextCurrent,
            bestNoUndoMoves: max(snapshot.bestNoUndoMoves, nextCurrent),
            totalUndosUsed: snapshot.totalUndosUsed
        )
        return persist(updated)
    }

    @discardableResult
    public func recordUndoUsed() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let updated = UndoStreakSnapshot(
            currentNoUndoMoves: 0,
            bestNoUndoMoves: snapshot.bestNoUndoMoves,
            totalUndosUsed: snapshot.totalUndosUsed + 1
        )
        return persist(updated)
    }

    public func reset() {
        store.clear()
        snapshot = UndoStreakSnapshot()
        lastError = nil
    }

    private func persist(_ updated: UndoStreakSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as UndoStreakError {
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

public enum UndoStreakVisualState: String, Equatable, Sendable {
    case building
    case hotStreak
}

@available(macOS 11.0, iOS 14.0, *)
public struct UndoStreakCardView: View {
    public let snapshot: UndoStreakSnapshot

    public init(snapshot: UndoStreakSnapshot) {
        self.snapshot = snapshot
    }

    public var visualState: UndoStreakVisualState {
        snapshot.isHotStreak ? .hotStreak : .building
    }

    public var accessibilitySummary: String {
        switch visualState {
        case .building:
            return "Undo-free streak \(snapshot.currentNoUndoMoves) moves, best \(snapshot.bestNoUndoMoves)"
        case .hotStreak:
            return "Hot undo-free streak \(snapshot.currentNoUndoMoves) moves, best \(snapshot.bestNoUndoMoves)"
        }
    }

    public var accessibilityHintText: String {
        "Make consecutive moves without using Undo to build your best clean streak."
    }

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: visualState == .hotStreak ? "flame.fill" : "shield")
                .foregroundColor(visualState == .hotStreak ? .orange : .secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text("No-Undo Streak")
                    .font(.caption.weight(.semibold))
                Text("Current \(snapshot.currentNoUndoMoves) · Best \(snapshot.bestNoUndoMoves)")
                    .font(.caption2.monospacedDigit())
                    .foregroundColor(.secondary)
            }
            Spacer()
            Text("Undos \(snapshot.totalUndosUsed)")
                .font(.caption2.monospacedDigit())
                .foregroundColor(.secondary)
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
public struct UndoStreakErrorBannerView: View {
    public let error: UndoStreakError
    public let onReset: (() -> Void)?

    public init(error: UndoStreakError, onReset: (() -> Void)? = nil) {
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
        .accessibilityHint(Text("Activate Reset to clear corrupted undo-free streak data."))
    }
}
#endif
