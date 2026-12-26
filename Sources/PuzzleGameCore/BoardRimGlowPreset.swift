import Foundation

public enum BoardRimGlowStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case soft
    case halo
    case bright

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .soft:
            return "Soft"
        case .halo:
            return "Halo"
        case .bright:
            return "Bright"
        }
    }

    public var rimGlowOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .soft:
            return 0.08
        case .halo:
            return 0.16
        case .bright:
            return 0.26
        }
    }
}

public struct BoardRimGlowPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardRimGlowStyle
    public let pulseOnHighScore: Bool
    public let dimInLowPowerMode: Bool

    public init(
        style: BoardRimGlowStyle = .soft,
        pulseOnHighScore: Bool = true,
        dimInLowPowerMode: Bool = true
    ) {
        self.style = style
        self.pulseOnHighScore = pulseOnHighScore
        self.dimInLowPowerMode = dimInLowPowerMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveRimGlowOpacity(isNewHighScore: Bool = false, isLowPowerMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.rimGlowOpacity
        if pulseOnHighScore && isNewHighScore {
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
        if pulseOnHighScore {
            suffixes.append("score-pulse")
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

public enum BoardRimGlowPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board rim glow preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board rim glow preset changes. Please try again."
        }
    }
}

public protocol BoardRimGlowPresetStore {
    func load() throws -> BoardRimGlowPresetSnapshot
    func save(_ snapshot: BoardRimGlowPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardRimGlowPresetStore: BoardRimGlowPresetStore {
    private var snapshot: BoardRimGlowPresetSnapshot

    public init(initialSnapshot: BoardRimGlowPresetSnapshot = BoardRimGlowPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardRimGlowPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardRimGlowPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardRimGlowPresetSnapshot()
    }
}

public final class UserDefaultsBoardRimGlowPresetStore: BoardRimGlowPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_rim_glow_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardRimGlowPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardRimGlowPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardRimGlowPresetSnapshot.self, from: data)
        } catch {
            throw BoardRimGlowPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardRimGlowPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardRimGlowPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardRimGlowPresetController {
    private let store: BoardRimGlowPresetStore
    public private(set) var snapshot: BoardRimGlowPresetSnapshot
    public private(set) var lastError: BoardRimGlowPresetError?

    public init(store: BoardRimGlowPresetStore = InMemoryBoardRimGlowPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardRimGlowPresetError {
            self.snapshot = BoardRimGlowPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardRimGlowPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardRimGlowStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardRimGlowPresetSnapshot(
            style: style,
            pulseOnHighScore: snapshot.pulseOnHighScore,
            dimInLowPowerMode: snapshot.dimInLowPowerMode
        )
        return persist(next)
    }

    @discardableResult
    public func setPulseOnHighScore(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.pulseOnHighScore != enabled else {
            return false
        }
        let next = BoardRimGlowPresetSnapshot(
            style: snapshot.style,
            pulseOnHighScore: enabled,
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
        let next = BoardRimGlowPresetSnapshot(
            style: snapshot.style,
            pulseOnHighScore: snapshot.pulseOnHighScore,
            dimInLowPowerMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardRimGlowPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardRimGlowPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardRimGlowPresetError {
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

public enum BoardRimGlowPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardRimGlowPresetCardView: View {
    public let snapshot: BoardRimGlowPresetSnapshot
    public let onSelectStyle: ((BoardRimGlowStyle) -> Void)?
    public let onTogglePulseOnHighScore: (() -> Void)?
    public let onToggleDimInLowPowerMode: (() -> Void)?

    public init(
        snapshot: BoardRimGlowPresetSnapshot,
        onSelectStyle: ((BoardRimGlowStyle) -> Void)? = nil,
        onTogglePulseOnHighScore: (() -> Void)? = nil,
        onToggleDimInLowPowerMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onTogglePulseOnHighScore = onTogglePulseOnHighScore
        self.onToggleDimInLowPowerMode = onToggleDimInLowPowerMode
    }

    public var visualState: BoardRimGlowPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .soft:
            return .light
        case .halo, .bright:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Score Pulse: Disabled"
        }
        return snapshot.pulseOnHighScore ? "Score Pulse: On" : "Score Pulse: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Power Dim: Disabled"
        }
        return snapshot.dimInLowPowerMode ? "Power Dim: On" : "Power Dim: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board rim glow: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.pulseOnHighScore {
            parts.append("Pulsed on a new high score")
        }
        if snapshot.dimInLowPowerMode {
            parts.append("Dimmed in low power mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Rim Glow")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardRimGlowStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onTogglePulseOnHighScore?() }) {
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
public struct BoardRimGlowPresetErrorBannerView: View {
    public let error: BoardRimGlowPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardRimGlowPresetError, onReset: (() -> Void)? = nil) {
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
