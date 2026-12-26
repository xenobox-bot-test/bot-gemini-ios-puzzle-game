import Foundation

public enum BoardAccentGlowStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case calm
    case vivid
    case radiant

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .calm:
            return "Calm"
        case .vivid:
            return "Vivid"
        case .radiant:
            return "Radiant"
        }
    }

    public var accentGlowOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .calm:
            return 0.08
        case .vivid:
            return 0.18
        case .radiant:
            return 0.3
        }
    }
}

public struct BoardAccentGlowPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardAccentGlowStyle
    public let reactToNewBest: Bool
    public let dimInLowPowerMode: Bool

    public init(
        style: BoardAccentGlowStyle = .calm,
        reactToNewBest: Bool = true,
        dimInLowPowerMode: Bool = true
    ) {
        self.style = style
        self.reactToNewBest = reactToNewBest
        self.dimInLowPowerMode = dimInLowPowerMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveAccentGlowOpacity(isNewBest: Bool = false, isLowPowerMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.accentGlowOpacity
        if reactToNewBest && isNewBest {
            value *= 1.2
        }
        if dimInLowPowerMode && isLowPowerMode {
            value *= 0.5
        }
        return min(max(value, 0.0), 1.0)
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if reactToNewBest {
            suffixes.append("best-react")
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

public enum BoardAccentGlowPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board accent glow preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board accent glow preset changes. Please try again."
        }
    }
}

public protocol BoardAccentGlowPresetStore {
    func load() throws -> BoardAccentGlowPresetSnapshot
    func save(_ snapshot: BoardAccentGlowPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardAccentGlowPresetStore: BoardAccentGlowPresetStore {
    private var snapshot: BoardAccentGlowPresetSnapshot

    public init(initialSnapshot: BoardAccentGlowPresetSnapshot = BoardAccentGlowPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardAccentGlowPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardAccentGlowPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardAccentGlowPresetSnapshot()
    }
}

public final class UserDefaultsBoardAccentGlowPresetStore: BoardAccentGlowPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_accent_glow_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardAccentGlowPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardAccentGlowPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardAccentGlowPresetSnapshot.self, from: data)
        } catch {
            throw BoardAccentGlowPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardAccentGlowPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardAccentGlowPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardAccentGlowPresetController {
    private let store: BoardAccentGlowPresetStore
    public private(set) var snapshot: BoardAccentGlowPresetSnapshot
    public private(set) var lastError: BoardAccentGlowPresetError?

    public init(store: BoardAccentGlowPresetStore = InMemoryBoardAccentGlowPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardAccentGlowPresetError {
            self.snapshot = BoardAccentGlowPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardAccentGlowPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardAccentGlowStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardAccentGlowPresetSnapshot(
            style: style,
            reactToNewBest: snapshot.reactToNewBest,
            dimInLowPowerMode: snapshot.dimInLowPowerMode
        )
        return persist(next)
    }

    @discardableResult
    public func setReactToNewBest(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.reactToNewBest != enabled else {
            return false
        }
        let next = BoardAccentGlowPresetSnapshot(
            style: snapshot.style,
            reactToNewBest: enabled,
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
        let next = BoardAccentGlowPresetSnapshot(
            style: snapshot.style,
            reactToNewBest: snapshot.reactToNewBest,
            dimInLowPowerMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardAccentGlowPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardAccentGlowPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardAccentGlowPresetError {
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

public enum BoardAccentGlowPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardAccentGlowPresetCardView: View {
    public let snapshot: BoardAccentGlowPresetSnapshot
    public let onSelectStyle: ((BoardAccentGlowStyle) -> Void)?
    public let onToggleReactToNewBest: (() -> Void)?
    public let onToggleDimInLowPowerMode: (() -> Void)?

    public init(
        snapshot: BoardAccentGlowPresetSnapshot,
        onSelectStyle: ((BoardAccentGlowStyle) -> Void)? = nil,
        onToggleReactToNewBest: (() -> Void)? = nil,
        onToggleDimInLowPowerMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleReactToNewBest = onToggleReactToNewBest
        self.onToggleDimInLowPowerMode = onToggleDimInLowPowerMode
    }

    public var visualState: BoardAccentGlowPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .calm:
            return .light
        case .vivid, .radiant:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Best React: Disabled"
        }
        return snapshot.reactToNewBest ? "Best React: On" : "Best React: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Power Dim: Disabled"
        }
        return snapshot.dimInLowPowerMode ? "Power Dim: On" : "Power Dim: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board accent glow: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.reactToNewBest {
            parts.append("Highlighted on a new best score")
        }
        if snapshot.dimInLowPowerMode {
            parts.append("Dimmed in low power mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Accent Glow")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardAccentGlowStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleReactToNewBest?() }) {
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
public struct BoardAccentGlowPresetErrorBannerView: View {
    public let error: BoardAccentGlowPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardAccentGlowPresetError, onReset: (() -> Void)? = nil) {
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
