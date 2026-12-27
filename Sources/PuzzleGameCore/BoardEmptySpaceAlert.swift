import Foundation

public struct BoardEmptySpaceAlertSnapshot: Codable, Equatable, Sendable {
    public static let allowedThresholds: [Int] = [1, 2, 3, 4]

    public let isEnabled: Bool
    public let warningThreshold: Int
    public let alertsTriggeredCount: Int
    public let acknowledgedEmptyCount: Int?

    public init(
        isEnabled: Bool = true,
        warningThreshold: Int = 2,
        alertsTriggeredCount: Int = 0,
        acknowledgedEmptyCount: Int? = nil
    ) {
        self.isEnabled = isEnabled
        self.warningThreshold = Self.allowedThresholds.contains(warningThreshold) ? warningThreshold : 2
        self.alertsTriggeredCount = max(0, alertsTriggeredCount)
        if let acknowledgedEmptyCount {
            self.acknowledgedEmptyCount = max(0, acknowledgedEmptyCount)
        } else {
            self.acknowledgedEmptyCount = nil
        }
    }

    public func shouldWarn(emptyCells: Int) -> Bool {
        guard isEnabled, emptyCells >= 0, emptyCells <= warningThreshold else {
            return false
        }
        return acknowledgedEmptyCount != emptyCells
    }

    public var statusLabel: String {
        isEnabled ? "Warn at <= \(warningThreshold) empty" : "Empty-space alert off"
    }
}

public enum BoardEmptySpaceAlertError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidThreshold
    case invalidEmptyCellCount

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Board empty-space alert settings could not be loaded."
        case .saveFailed:
            return "Board empty-space alert settings could not be saved."
        case .invalidThreshold:
            return "Warning threshold must be between 1 and 4 empty cells."
        case .invalidEmptyCellCount:
            return "Empty cell count cannot be negative."
        }
    }
}

public protocol BoardEmptySpaceAlertStore: AnyObject {
    func load() throws -> BoardEmptySpaceAlertSnapshot
    func save(_ snapshot: BoardEmptySpaceAlertSnapshot) throws
    func clear()
}

public final class InMemoryBoardEmptySpaceAlertStore: BoardEmptySpaceAlertStore {
    private var snapshot: BoardEmptySpaceAlertSnapshot

    public init(initialSnapshot: BoardEmptySpaceAlertSnapshot = BoardEmptySpaceAlertSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardEmptySpaceAlertSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardEmptySpaceAlertSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardEmptySpaceAlertSnapshot()
    }
}

public final class UserDefaultsBoardEmptySpaceAlertStore: BoardEmptySpaceAlertStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_empty_space_alert.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardEmptySpaceAlertSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardEmptySpaceAlertSnapshot()
        }
        guard let rawObject = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rawThreshold = rawObject["warningThreshold"] as? Int,
              BoardEmptySpaceAlertSnapshot.allowedThresholds.contains(rawThreshold) else {
            throw BoardEmptySpaceAlertError.corruptedData
        }
        do {
            return try decoder.decode(BoardEmptySpaceAlertSnapshot.self, from: data)
        } catch {
            throw BoardEmptySpaceAlertError.corruptedData
        }
    }

    public func save(_ snapshot: BoardEmptySpaceAlertSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardEmptySpaceAlertError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardEmptySpaceAlertController {
    private let store: BoardEmptySpaceAlertStore
    public private(set) var snapshot: BoardEmptySpaceAlertSnapshot
    public private(set) var lastError: BoardEmptySpaceAlertError?

    public init(store: BoardEmptySpaceAlertStore = InMemoryBoardEmptySpaceAlertStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardEmptySpaceAlertError {
            self.snapshot = BoardEmptySpaceAlertSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardEmptySpaceAlertSnapshot()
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
        return persist(BoardEmptySpaceAlertSnapshot(
            isEnabled: enabled,
            warningThreshold: snapshot.warningThreshold,
            alertsTriggeredCount: snapshot.alertsTriggeredCount,
            acknowledgedEmptyCount: snapshot.acknowledgedEmptyCount
        ))
    }

    @discardableResult
    public func selectThreshold(_ threshold: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard BoardEmptySpaceAlertSnapshot.allowedThresholds.contains(threshold) else {
            lastError = .invalidThreshold
            return false
        }
        guard snapshot.warningThreshold != threshold else {
            return false
        }
        return persist(BoardEmptySpaceAlertSnapshot(
            isEnabled: snapshot.isEnabled,
            warningThreshold: threshold,
            alertsTriggeredCount: snapshot.alertsTriggeredCount,
            acknowledgedEmptyCount: nil
        ))
    }

    @discardableResult
    public func evaluate(emptyCells: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard emptyCells >= 0 else {
            lastError = .invalidEmptyCellCount
            return false
        }
        if emptyCells > snapshot.warningThreshold {
            if snapshot.acknowledgedEmptyCount != nil {
                _ = persist(BoardEmptySpaceAlertSnapshot(
                    isEnabled: snapshot.isEnabled,
                    warningThreshold: snapshot.warningThreshold,
                    alertsTriggeredCount: snapshot.alertsTriggeredCount,
                    acknowledgedEmptyCount: nil
                ))
            }
            return false
        }
        guard snapshot.shouldWarn(emptyCells: emptyCells) else {
            return false
        }
        return persist(BoardEmptySpaceAlertSnapshot(
            isEnabled: snapshot.isEnabled,
            warningThreshold: snapshot.warningThreshold,
            alertsTriggeredCount: snapshot.alertsTriggeredCount + 1,
            acknowledgedEmptyCount: emptyCells
        ))
    }

    public func reset() {
        store.clear()
        snapshot = BoardEmptySpaceAlertSnapshot()
        lastError = nil
    }

    private func persist(_ updated: BoardEmptySpaceAlertSnapshot) -> Bool {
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
        } catch let error as BoardEmptySpaceAlertError {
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

public enum BoardEmptySpaceAlertVisualState: String, Equatable, Sendable {
    case active
    case muted
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardEmptySpaceAlertCardView: View {
    public let snapshot: BoardEmptySpaceAlertSnapshot
    public let onToggleEnabled: (() -> Void)?
    public let onSelectThreshold: ((Int) -> Void)?

    public init(
        snapshot: BoardEmptySpaceAlertSnapshot,
        onToggleEnabled: (() -> Void)? = nil,
        onSelectThreshold: ((Int) -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onToggleEnabled = onToggleEnabled
        self.onSelectThreshold = onSelectThreshold
    }

    public var visualState: BoardEmptySpaceAlertVisualState {
        snapshot.isEnabled ? .active : .muted
    }

    public var accessibilitySummary: String {
        snapshot.isEnabled
            ? "Empty space alert active at \(snapshot.warningThreshold) or fewer cells, triggered \(snapshot.alertsTriggeredCount) times"
            : "Empty space alert disabled"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Empty-Space Alert")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
                    .foregroundColor(snapshot.isEnabled ? .accentColor : .secondary)
            }
            if let onToggleEnabled {
                Button(snapshot.isEnabled ? "Turn Off" : "Turn On", action: onToggleEnabled)
                    .accessibilityLabel(snapshot.isEnabled ? "Disable empty-space alert" : "Enable empty-space alert")
            }
            if snapshot.isEnabled, let onSelectThreshold {
                HStack(spacing: 6) {
                    ForEach(BoardEmptySpaceAlertSnapshot.allowedThresholds, id: \.self) { threshold in
                        Button("\(threshold)") {
                            onSelectThreshold(threshold)
                        }
                        .accessibilityLabel("Set empty-space warning threshold to \(threshold)")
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
public struct BoardEmptySpaceAlertErrorBannerView: View {
    public let error: BoardEmptySpaceAlertError
    public let onReset: () -> Void

    public init(error: BoardEmptySpaceAlertError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .accessibilityLabel("Reset empty-space alert settings")
        }
        .padding(10)
    }
}
#endif
