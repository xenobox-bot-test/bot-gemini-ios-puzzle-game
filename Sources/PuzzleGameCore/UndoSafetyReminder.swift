import Foundation

public struct UndoSafetyReminderSnapshot: Codable, Equatable, Sendable {
    public static let allowedThresholds: [Int] = [5, 10, 15, 20, 30]

    public let isEnabled: Bool
    public let minimumCleanMoves: Int
    public let remindersShownCount: Int
    public let lastAcknowledgedStreak: Int

    public init(
        isEnabled: Bool = true,
        minimumCleanMoves: Int = 10,
        remindersShownCount: Int = 0,
        lastAcknowledgedStreak: Int = 0
    ) {
        self.isEnabled = isEnabled
        self.minimumCleanMoves = Self.allowedThresholds.contains(minimumCleanMoves) ? minimumCleanMoves : 10
        self.remindersShownCount = max(0, remindersShownCount)
        self.lastAcknowledgedStreak = max(0, lastAcknowledgedStreak)
    }

    public func shouldRemind(forCleanMoveStreak streak: Int) -> Bool {
        isEnabled && streak >= minimumCleanMoves && streak != lastAcknowledgedStreak
    }

    public var statusLabel: String {
        isEnabled ? "Remind at \(minimumCleanMoves) clean moves" : "Undo safety reminder off"
    }
}

public enum UndoSafetyReminderError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidThreshold

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Undo safety reminder settings could not be loaded."
        case .saveFailed:
            return "Undo safety reminder settings could not be saved."
        case .invalidThreshold:
            return "Undo safety reminder threshold is not supported."
        }
    }
}

public protocol UndoSafetyReminderStore: AnyObject {
    func load() throws -> UndoSafetyReminderSnapshot
    func save(_ snapshot: UndoSafetyReminderSnapshot) throws
    func clear()
}

public final class InMemoryUndoSafetyReminderStore: UndoSafetyReminderStore {
    private var snapshot: UndoSafetyReminderSnapshot

    public init(initialSnapshot: UndoSafetyReminderSnapshot = UndoSafetyReminderSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> UndoSafetyReminderSnapshot {
        snapshot
    }

    public func save(_ snapshot: UndoSafetyReminderSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = UndoSafetyReminderSnapshot()
    }
}

public final class UserDefaultsUndoSafetyReminderStore: UndoSafetyReminderStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.undo_safety_reminder.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> UndoSafetyReminderSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return UndoSafetyReminderSnapshot()
        }
        guard let rawObject = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rawThreshold = rawObject["minimumCleanMoves"] as? Int,
              UndoSafetyReminderSnapshot.allowedThresholds.contains(rawThreshold) else {
            throw UndoSafetyReminderError.corruptedData
        }
        do {
            return try decoder.decode(UndoSafetyReminderSnapshot.self, from: data)
        } catch {
            throw UndoSafetyReminderError.corruptedData
        }
    }

    public func save(_ snapshot: UndoSafetyReminderSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw UndoSafetyReminderError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class UndoSafetyReminderController {
    private let store: UndoSafetyReminderStore
    public private(set) var snapshot: UndoSafetyReminderSnapshot
    public private(set) var lastError: UndoSafetyReminderError?

    public init(store: UndoSafetyReminderStore = InMemoryUndoSafetyReminderStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as UndoSafetyReminderError {
            self.snapshot = UndoSafetyReminderSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = UndoSafetyReminderSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func setEnabled(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled != enabled else {
            return false
        }
        return persist(UndoSafetyReminderSnapshot(
            isEnabled: enabled,
            minimumCleanMoves: snapshot.minimumCleanMoves,
            remindersShownCount: snapshot.remindersShownCount,
            lastAcknowledgedStreak: snapshot.lastAcknowledgedStreak
        ))
    }

    @discardableResult
    public func selectThreshold(_ threshold: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard UndoSafetyReminderSnapshot.allowedThresholds.contains(threshold) else {
            lastError = .invalidThreshold
            return false
        }
        guard snapshot.minimumCleanMoves != threshold else {
            return false
        }
        return persist(UndoSafetyReminderSnapshot(
            isEnabled: snapshot.isEnabled,
            minimumCleanMoves: threshold,
            remindersShownCount: snapshot.remindersShownCount,
            lastAcknowledgedStreak: snapshot.lastAcknowledgedStreak
        ))
    }

    @discardableResult
    public func recordReminderShown(forCleanMoveStreak streak: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.shouldRemind(forCleanMoveStreak: streak) else {
            return false
        }
        return persist(UndoSafetyReminderSnapshot(
            isEnabled: snapshot.isEnabled,
            minimumCleanMoves: snapshot.minimumCleanMoves,
            remindersShownCount: snapshot.remindersShownCount + 1,
            lastAcknowledgedStreak: streak
        ))
    }

    public func shouldPromptBeforeUndo(cleanMoveStreak: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        return snapshot.shouldRemind(forCleanMoveStreak: cleanMoveStreak)
    }

    public func reset() {
        store.clear()
        snapshot = UndoSafetyReminderSnapshot()
        lastError = nil
    }

    private func persist(_ updated: UndoSafetyReminderSnapshot) -> Bool {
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
        } catch let error as UndoSafetyReminderError {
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

public enum UndoSafetyReminderVisualState: String, Equatable, Sendable {
    case active
    case muted
}

@available(macOS 11.0, iOS 14.0, *)
public struct UndoSafetyReminderCardView: View {
    public let snapshot: UndoSafetyReminderSnapshot
    public let onToggleEnabled: (() -> Void)?
    public let onSelectThreshold: ((Int) -> Void)?

    public init(
        snapshot: UndoSafetyReminderSnapshot,
        onToggleEnabled: (() -> Void)? = nil,
        onSelectThreshold: ((Int) -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onToggleEnabled = onToggleEnabled
        self.onSelectThreshold = onSelectThreshold
    }

    public var visualState: UndoSafetyReminderVisualState {
        snapshot.isEnabled ? .active : .muted
    }

    public var accessibilitySummary: String {
        snapshot.isEnabled
            ? "Undo safety reminder active at \(snapshot.minimumCleanMoves) clean moves, shown \(snapshot.remindersShownCount) times"
            : "Undo safety reminder disabled"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Undo Safety Reminder")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
                    .foregroundColor(snapshot.isEnabled ? .accentColor : .secondary)
            }
            if let onToggleEnabled {
                Button(snapshot.isEnabled ? "Turn Off" : "Turn On", action: onToggleEnabled)
                    .accessibilityLabel(snapshot.isEnabled ? "Disable undo safety reminder" : "Enable undo safety reminder")
            }
            if snapshot.isEnabled, let onSelectThreshold {
                HStack(spacing: 6) {
                    ForEach(UndoSafetyReminderSnapshot.allowedThresholds, id: \.self) { threshold in
                        Button("\(threshold)") {
                            onSelectThreshold(threshold)
                        }
                        .accessibilityLabel("Set reminder threshold to \(threshold) clean moves")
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
public struct UndoSafetyReminderErrorBannerView: View {
    public let error: UndoSafetyReminderError
    public let onReset: () -> Void

    public init(error: UndoSafetyReminderError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .accessibilityLabel("Reset undo safety reminder settings")
        }
        .padding(10)
    }
}
#endif
