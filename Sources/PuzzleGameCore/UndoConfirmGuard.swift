import Foundation

public struct UndoConfirmGuardSnapshot: Codable, Equatable, Sendable {
    public static let allowedScoreThresholds: [Int] = [0, 500, 1000, 2000, 5000]
    public static let defaultMinimumScoreThreshold: Int = 1000

    public let isEnabled: Bool
    public let minimumScoreThreshold: Int
    public let confirmEvenOnFirstUndo: Bool

    public init(
        isEnabled: Bool = true,
        minimumScoreThreshold: Int = defaultMinimumScoreThreshold,
        confirmEvenOnFirstUndo: Bool = false
    ) {
        self.isEnabled = isEnabled
        if Self.allowedScoreThresholds.contains(minimumScoreThreshold) {
            self.minimumScoreThreshold = minimumScoreThreshold
        } else {
            self.minimumScoreThreshold = Self.defaultMinimumScoreThreshold
        }
        self.confirmEvenOnFirstUndo = confirmEvenOnFirstUndo
    }

    public func shouldConfirmUndo(currentScore: Int, undoCountInGame: Int = 0) -> Bool {
        guard isEnabled else {
            return false
        }
        let clampedScore = max(0, currentScore)
        if confirmEvenOnFirstUndo && undoCountInGame == 0 {
            return true
        }
        return clampedScore >= minimumScoreThreshold
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        if minimumScoreThreshold == 0 {
            return confirmEvenOnFirstUndo ? "Always (first undo)" : "Always"
        }
        let suffix = confirmEvenOnFirstUndo ? " + first undo" : ""
        return "Score ≥ \(minimumScoreThreshold)\(suffix)"
    }
}

public enum UndoConfirmGuardError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Undo confirmation guard settings could not be loaded."
        case .saveFailed:
            return "Undo confirmation guard settings could not be saved."
        }
    }
}

public protocol UndoConfirmGuardStore {
    func load() throws -> UndoConfirmGuardSnapshot
    func save(_ snapshot: UndoConfirmGuardSnapshot) throws
    func clear()
}

public final class InMemoryUndoConfirmGuardStore: UndoConfirmGuardStore {
    private var snapshot: UndoConfirmGuardSnapshot

    public init(initialSnapshot: UndoConfirmGuardSnapshot = UndoConfirmGuardSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> UndoConfirmGuardSnapshot {
        snapshot
    }

    public func save(_ snapshot: UndoConfirmGuardSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = UndoConfirmGuardSnapshot()
    }
}

public final class UserDefaultsUndoConfirmGuardStore: UndoConfirmGuardStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.undo_confirm_guard.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> UndoConfirmGuardSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return UndoConfirmGuardSnapshot()
        }
        let decoded: UndoConfirmGuardSnapshot
        do {
            decoded = try decoder.decode(UndoConfirmGuardSnapshot.self, from: data)
        } catch {
            throw UndoConfirmGuardError.corruptedData
        }
        guard let rawObject = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rawThreshold = rawObject["minimumScoreThreshold"] as? Int,
              UndoConfirmGuardSnapshot.allowedScoreThresholds.contains(rawThreshold) else {
            throw UndoConfirmGuardError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: UndoConfirmGuardSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw UndoConfirmGuardError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class UndoConfirmGuardController {
    private let store: UndoConfirmGuardStore
    public private(set) var snapshot: UndoConfirmGuardSnapshot
    public private(set) var lastError: UndoConfirmGuardError?

    public init(store: UndoConfirmGuardStore = InMemoryUndoConfirmGuardStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as UndoConfirmGuardError {
            self.snapshot = UndoConfirmGuardSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = UndoConfirmGuardSnapshot()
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
        return persist(UndoConfirmGuardSnapshot(
            isEnabled: enabled,
            minimumScoreThreshold: snapshot.minimumScoreThreshold,
            confirmEvenOnFirstUndo: snapshot.confirmEvenOnFirstUndo
        ))
    }

    @discardableResult
    public func selectMinimumScoreThreshold(_ threshold: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard UndoConfirmGuardSnapshot.allowedScoreThresholds.contains(threshold) else {
            return false
        }
        guard snapshot.minimumScoreThreshold != threshold else {
            return false
        }
        return persist(UndoConfirmGuardSnapshot(
            isEnabled: snapshot.isEnabled,
            minimumScoreThreshold: threshold,
            confirmEvenOnFirstUndo: snapshot.confirmEvenOnFirstUndo
        ))
    }

    @discardableResult
    public func setConfirmEvenOnFirstUndo(_ confirm: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.confirmEvenOnFirstUndo != confirm else {
            return false
        }
        return persist(UndoConfirmGuardSnapshot(
            isEnabled: snapshot.isEnabled,
            minimumScoreThreshold: snapshot.minimumScoreThreshold,
            confirmEvenOnFirstUndo: confirm
        ))
    }

    public func shouldConfirmUndo(currentScore: Int, undoCountInGame: Int = 0) -> Bool {
        snapshot.shouldConfirmUndo(currentScore: currentScore, undoCountInGame: undoCountInGame)
    }

    public func reset() {
        store.clear()
        snapshot = UndoConfirmGuardSnapshot()
        lastError = nil
    }

    private func persist(_ updated: UndoConfirmGuardSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as UndoConfirmGuardError {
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
public enum UndoConfirmGuardVisualState: Equatable, Sendable {
    case disabled
    case thresholded
    case alwaysConfirm
}

@available(macOS 11.0, iOS 14.0, *)
public struct UndoConfirmGuardCardView: View {
    public let snapshot: UndoConfirmGuardSnapshot
    public let onToggleEnabled: (() -> Void)?
    public let onSelectThreshold: ((Int) -> Void)?
    public let onToggleConfirmFirstUndo: (() -> Void)?

    public init(
        snapshot: UndoConfirmGuardSnapshot,
        onToggleEnabled: (() -> Void)? = nil,
        onSelectThreshold: ((Int) -> Void)? = nil,
        onToggleConfirmFirstUndo: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onToggleEnabled = onToggleEnabled
        self.onSelectThreshold = onSelectThreshold
        self.onToggleConfirmFirstUndo = onToggleConfirmFirstUndo
    }

    public var visualState: UndoConfirmGuardVisualState {
        guard snapshot.isEnabled else {
            return .disabled
        }
        if snapshot.minimumScoreThreshold == 0 {
            return .alwaysConfirm
        }
        return .thresholded
    }

    public var accessibilitySummary: String {
        var parts = ["Undo confirmation guard: \(snapshot.statusLabel)"]
        if snapshot.confirmEvenOnFirstUndo {
            parts.append("Confirm on first undo enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Undo Confirm Guard")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            Button(action: { onToggleEnabled?() }) {
                Text(snapshot.isEnabled ? "Guard: On" : "Guard: Off")
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(UndoConfirmGuardSnapshot.allowedScoreThresholds, id: \.self) { threshold in
                    Button(action: { onSelectThreshold?(threshold) }) {
                        Text(threshold == 0 ? "Always" : "\(threshold)")
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                    }
                }
            }

            Button(action: { onToggleConfirmFirstUndo?() }) {
                Text(snapshot.confirmEvenOnFirstUndo ? "First Undo: Confirm" : "First Undo: Threshold")
                    .font(.caption)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct UndoConfirmGuardErrorBannerView: View {
    public let error: UndoConfirmGuardError
    public let onReset: (() -> Void)?

    public init(error: UndoConfirmGuardError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.caption)
            Spacer()
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption)
            }
        }
        .padding(8)
    }
}
#endif
