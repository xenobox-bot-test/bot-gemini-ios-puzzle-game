import Foundation

public enum BoardRotationDirection: String, Codable, Equatable, Sendable, CaseIterable {
    case clockwise
    case counterClockwise

    public var displayName: String {
        switch self {
        case .clockwise:
            return "Clockwise"
        case .counterClockwise:
            return "Counter-clockwise"
        }
    }
}

public struct BoardRotationHintSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let preferredDirection: BoardRotationDirection
    public let totalHintsShown: Int
    public let isHintVisible: Bool

    public init(
        isEnabled: Bool = true,
        preferredDirection: BoardRotationDirection = .clockwise,
        totalHintsShown: Int = 0,
        isHintVisible: Bool = false
    ) {
        self.isEnabled = isEnabled
        self.preferredDirection = preferredDirection
        self.totalHintsShown = max(0, totalHintsShown)
        self.isHintVisible = isEnabled ? isHintVisible : false
    }

    public var statusLabel: String {
        if !isEnabled {
            return "Rotation hints off"
        }
        return isHintVisible ? "Try rotating \(preferredDirection.displayName.lowercased())" : "Rotation hint ready"
    }
}

public enum BoardRotationHintError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Board rotation hint data could not be loaded."
        case .saveFailed:
            return "Board rotation hint data could not be saved."
        }
    }
}

public protocol BoardRotationHintStore {
    func load() throws -> BoardRotationHintSnapshot
    func save(_ snapshot: BoardRotationHintSnapshot) throws
    func clear()
}

public final class InMemoryBoardRotationHintStore: BoardRotationHintStore {
    private var snapshot: BoardRotationHintSnapshot

    public init(initialSnapshot: BoardRotationHintSnapshot = BoardRotationHintSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardRotationHintSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardRotationHintSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardRotationHintSnapshot()
    }
}

public final class UserDefaultsBoardRotationHintStore: BoardRotationHintStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private struct RawSnapshot: Decodable {
        let isEnabled: Bool
        let preferredDirection: BoardRotationDirection
        let totalHintsShown: Int
        let isHintVisible: Bool
    }

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_rotation_hint.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardRotationHintSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardRotationHintSnapshot()
        }
        do {
            let raw = try decoder.decode(RawSnapshot.self, from: data)
            guard raw.totalHintsShown >= 0 else {
                throw BoardRotationHintError.corruptedData
            }
            return BoardRotationHintSnapshot(
                isEnabled: raw.isEnabled,
                preferredDirection: raw.preferredDirection,
                totalHintsShown: raw.totalHintsShown,
                isHintVisible: raw.isHintVisible
            )
        } catch let error as BoardRotationHintError {
            throw error
        } catch {
            throw BoardRotationHintError.corruptedData
        }
    }

    public func save(_ snapshot: BoardRotationHintSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardRotationHintError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardRotationHintController {
    private let store: BoardRotationHintStore
    public private(set) var snapshot: BoardRotationHintSnapshot
    public private(set) var lastError: BoardRotationHintError?

    public init(store: BoardRotationHintStore = InMemoryBoardRotationHintStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardRotationHintError {
            self.snapshot = BoardRotationHintSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardRotationHintSnapshot()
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
        let updated = BoardRotationHintSnapshot(
            isEnabled: isEnabled,
            preferredDirection: snapshot.preferredDirection,
            totalHintsShown: snapshot.totalHintsShown,
            isHintVisible: isEnabled ? snapshot.isHintVisible : false
        )
        return persist(updated)
    }

    @discardableResult
    public func showHint(direction: BoardRotationDirection? = nil) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        let updated = BoardRotationHintSnapshot(
            isEnabled: true,
            preferredDirection: direction ?? snapshot.preferredDirection,
            totalHintsShown: snapshot.totalHintsShown + 1,
            isHintVisible: true
        )
        return persist(updated)
    }

    @discardableResult
    public func dismissHint() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isHintVisible else {
            return false
        }
        let updated = BoardRotationHintSnapshot(
            isEnabled: snapshot.isEnabled,
            preferredDirection: snapshot.preferredDirection,
            totalHintsShown: snapshot.totalHintsShown,
            isHintVisible: false
        )
        return persist(updated)
    }

    @discardableResult
    public func selectDirection(_ direction: BoardRotationDirection) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.preferredDirection != direction else {
            return false
        }
        let updated = BoardRotationHintSnapshot(
            isEnabled: snapshot.isEnabled,
            preferredDirection: direction,
            totalHintsShown: snapshot.totalHintsShown,
            isHintVisible: snapshot.isHintVisible
        )
        return persist(updated)
    }

    public func reset() {
        store.clear()
        snapshot = BoardRotationHintSnapshot()
        lastError = nil
    }

    private func persist(_ updated: BoardRotationHintSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as BoardRotationHintError {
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

public enum BoardRotationHintVisualState: String, Equatable, Sendable {
    case disabled
    case idle
    case showing
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardRotationHintCardView: View {
    public let snapshot: BoardRotationHintSnapshot
    public let onDismiss: (() -> Void)?
    public let onToggleEnabled: (() -> Void)?
    public let onSelectDirection: ((BoardRotationDirection) -> Void)?

    public init(
        snapshot: BoardRotationHintSnapshot,
        onDismiss: (() -> Void)? = nil,
        onToggleEnabled: (() -> Void)? = nil,
        onSelectDirection: ((BoardRotationDirection) -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onDismiss = onDismiss
        self.onToggleEnabled = onToggleEnabled
        self.onSelectDirection = onSelectDirection
    }

    public var visualState: BoardRotationHintVisualState {
        if !snapshot.isEnabled {
            return .disabled
        }
        return snapshot.isHintVisible ? .showing : .idle
    }

    public var accessibilitySummary: String {
        switch visualState {
        case .disabled:
            return "Board rotation hints are turned off."
        case .idle:
            return "Board rotation hints ready. Preferred direction \(snapshot.preferredDirection.displayName)."
        case .showing:
            let unit = snapshot.totalHintsShown == 1 ? "time" : "times"
            return "Try rotating \(snapshot.preferredDirection.displayName.lowercased()). Shown \(snapshot.totalHintsShown) \(unit)."
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: snapshot.preferredDirection == .clockwise ? "rotate.right" : "rotate.left")
                    .foregroundColor(visualState == .showing ? .accentColor : .secondary)
                Text(snapshot.statusLabel)
                    .font(.caption.weight(.semibold))
                Spacer()
                if visualState == .showing, let onDismiss {
                    Button("Dismiss", action: onDismiss)
                        .font(.caption2.weight(.semibold))
                } else if let onToggleEnabled {
                    Button(snapshot.isEnabled ? "Mute" : "Enable", action: onToggleEnabled)
                        .font(.caption2.weight(.semibold))
                }
            }
            if snapshot.isEnabled, let onSelectDirection {
                HStack(spacing: 6) {
                    ForEach(BoardRotationDirection.allCases, id: \.self) { direction in
                        Button(direction.displayName) {
                            onSelectDirection(direction)
                        }
                        .font(.caption2.weight(snapshot.preferredDirection == direction ? .bold : .regular))
                    }
                }
            }
        }
        .padding(10)
        .background(visualState == .showing ? Color.accentColor.opacity(0.12) : Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardRotationHintErrorBannerView: View {
    public let error: BoardRotationHintError
    public let onReset: (() -> Void)?

    public init(error: BoardRotationHintError, onReset: (() -> Void)? = nil) {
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
