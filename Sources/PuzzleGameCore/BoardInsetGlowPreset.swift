import Foundation

public enum BoardInsetGlowStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case gentle
    case luminous
    case vivid

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .gentle:
            return "Gentle"
        case .luminous:
            return "Luminous"
        case .vivid:
            return "Vivid"
        }
    }

    public var insetGlowOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .gentle:
            return 0.08
        case .luminous:
            return 0.16
        case .vivid:
            return 0.28
        }
    }
}

public struct BoardInsetGlowPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardInsetGlowStyle
    public let boostOnStreak: Bool
    public let dimInLowPowerMode: Bool

    public init(
        style: BoardInsetGlowStyle = .gentle,
        boostOnStreak: Bool = true,
        dimInLowPowerMode: Bool = true
    ) {
        self.style = style
        self.boostOnStreak = boostOnStreak
        self.dimInLowPowerMode = dimInLowPowerMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveInsetGlowOpacity(streakCount: Int = 0, isLowPowerMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.insetGlowOpacity
        if boostOnStreak && streakCount >= 3 {
            value *= 1.2
        }
        if dimInLowPowerMode && isLowPowerMode {
            value *= 0.55
        }
        return min(max(value, 0.0), 1.0)
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if boostOnStreak {
            suffixes.append("streak-boost")
        }
        if dimInLowPowerMode {
            suffixes.append("power-dim")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardInsetGlowPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board inset glow preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board inset glow preset changes. Please try again."
        }
    }
}

public protocol BoardInsetGlowPresetStore {
    func load() throws -> BoardInsetGlowPresetSnapshot
    func save(_ snapshot: BoardInsetGlowPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardInsetGlowPresetStore: BoardInsetGlowPresetStore {
    private var snapshot: BoardInsetGlowPresetSnapshot

    public init(initialSnapshot: BoardInsetGlowPresetSnapshot = BoardInsetGlowPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardInsetGlowPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardInsetGlowPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardInsetGlowPresetSnapshot()
    }
}

public final class UserDefaultsBoardInsetGlowPresetStore: BoardInsetGlowPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_inset_glow_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardInsetGlowPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardInsetGlowPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardInsetGlowPresetSnapshot.self, from: data)
        } catch {
            throw BoardInsetGlowPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardInsetGlowPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardInsetGlowPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardInsetGlowPresetController {
    private let store: BoardInsetGlowPresetStore
    public private(set) var snapshot: BoardInsetGlowPresetSnapshot
    public private(set) var lastError: BoardInsetGlowPresetError?

    public init(store: BoardInsetGlowPresetStore = InMemoryBoardInsetGlowPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardInsetGlowPresetError {
            self.snapshot = BoardInsetGlowPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardInsetGlowPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardInsetGlowStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardInsetGlowPresetSnapshot(
            style: style,
            boostOnStreak: snapshot.boostOnStreak,
            dimInLowPowerMode: snapshot.dimInLowPowerMode
        )
        return persist(next)
    }

    @discardableResult
    public func setBoostOnStreak(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.boostOnStreak != enabled else {
            return false
        }
        let next = BoardInsetGlowPresetSnapshot(
            style: snapshot.style,
            boostOnStreak: enabled,
            dimInLowPowerMode: snapshot.dimInLowPowerMode
        )
        return persist(next)
    }

    @discardableResult
    public func setDimInLowPowerMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.dimInLowPowerMode != enabled else {
            return false
        }
        let next = BoardInsetGlowPresetSnapshot(
            style: snapshot.style,
            boostOnStreak: snapshot.boostOnStreak,
            dimInLowPowerMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardInsetGlowPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardInsetGlowPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardInsetGlowPresetError {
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

public enum BoardInsetGlowPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardInsetGlowPresetCardView: View {
    public let snapshot: BoardInsetGlowPresetSnapshot
    public let onSelectStyle: ((BoardInsetGlowStyle) -> Void)?
    public let onToggleBoostOnStreak: (() -> Void)?
    public let onToggleDimInLowPowerMode: (() -> Void)?

    public init(
        snapshot: BoardInsetGlowPresetSnapshot,
        onSelectStyle: ((BoardInsetGlowStyle) -> Void)? = nil,
        onToggleBoostOnStreak: (() -> Void)? = nil,
        onToggleDimInLowPowerMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleBoostOnStreak = onToggleBoostOnStreak
        self.onToggleDimInLowPowerMode = onToggleDimInLowPowerMode
    }

    public var visualState: BoardInsetGlowPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .gentle:
            return .light
        case .luminous, .vivid:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Streak Boost: Disabled"
        }
        return snapshot.boostOnStreak ? "Streak Boost: On" : "Streak Boost: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Power Dim: Disabled"
        }
        return snapshot.dimInLowPowerMode ? "Power Dim: On" : "Power Dim: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board inset glow: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.boostOnStreak {
            parts.append("Boosted during streaks")
        }
        if snapshot.dimInLowPowerMode {
            parts.append("Dimmed in low power mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Inset Glow")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardInsetGlowStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleBoostOnStreak?() }) {
                    Text(firstToggleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleDimInLowPowerMode?() }) {
                    Text(secondToggleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardInsetGlowPresetErrorBannerView: View {
    public let error: BoardInsetGlowPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardInsetGlowPresetError, onReset: (() -> Void)? = nil) {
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
