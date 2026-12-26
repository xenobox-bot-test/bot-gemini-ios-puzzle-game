import Foundation

public enum BoardEdgeGlowLevel: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case gentle
    case vivid
    case bright

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .gentle:
            return "Gentle"
        case .vivid:
            return "Vivid"
        case .bright:
            return "Bright"
        }
    }

    public var radiusPoints: Double {
        switch self {
        case .off:
            return 0.0
        case .gentle:
            return 3.0
        case .vivid:
            return 6.0
        case .bright:
            return 10.0
        }
    }
}

public struct BoardEdgeGlowPresetSnapshot: Codable, Equatable, Sendable {
    public let level: BoardEdgeGlowLevel
    public let pulseOnBestScore: Bool
    public let dimInLowPowerMode: Bool

    public init(
        level: BoardEdgeGlowLevel = .gentle,
        pulseOnBestScore: Bool = true,
        dimInLowPowerMode: Bool = true
    ) {
        self.level = level
        self.pulseOnBestScore = pulseOnBestScore
        self.dimInLowPowerMode = dimInLowPowerMode
    }

    public var isEnabled: Bool {
        level != .off
    }

    public func effectiveRadius(isLowPowerMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if dimInLowPowerMode && isLowPowerMode {
            return level.radiusPoints * 0.5
        }
        return level.radiusPoints
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if pulseOnBestScore {
            suffixes.append("best-pulse")
        }
        if dimInLowPowerMode {
            suffixes.append("power-safe")
        }
        if suffixes.isEmpty {
            return level.displayName
        }
        return "\(level.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardEdgeGlowPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board edge glow preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board edge glow preset changes. Please try again."
        }
    }
}

public protocol BoardEdgeGlowPresetStore {
    func load() throws -> BoardEdgeGlowPresetSnapshot
    func save(_ snapshot: BoardEdgeGlowPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardEdgeGlowPresetStore: BoardEdgeGlowPresetStore {
    private var snapshot: BoardEdgeGlowPresetSnapshot

    public init(initialSnapshot: BoardEdgeGlowPresetSnapshot = BoardEdgeGlowPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardEdgeGlowPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardEdgeGlowPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardEdgeGlowPresetSnapshot()
    }
}

public final class UserDefaultsBoardEdgeGlowPresetStore: BoardEdgeGlowPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_edge_glow_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardEdgeGlowPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardEdgeGlowPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardEdgeGlowPresetSnapshot.self, from: data)
        } catch {
            throw BoardEdgeGlowPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardEdgeGlowPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardEdgeGlowPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardEdgeGlowPresetController {
    private let store: BoardEdgeGlowPresetStore
    public private(set) var snapshot: BoardEdgeGlowPresetSnapshot
    public private(set) var lastError: BoardEdgeGlowPresetError?

    public init(store: BoardEdgeGlowPresetStore = InMemoryBoardEdgeGlowPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardEdgeGlowPresetError {
            self.snapshot = BoardEdgeGlowPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardEdgeGlowPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectLevel(_ level: BoardEdgeGlowLevel) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.level != level else {
            return false
        }
        let next = BoardEdgeGlowPresetSnapshot(
            level: level,
            pulseOnBestScore: snapshot.pulseOnBestScore,
            dimInLowPowerMode: snapshot.dimInLowPowerMode
        )
        return persist(next)
    }

    @discardableResult
    public func setPulseOnBestScore(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.pulseOnBestScore != enabled else {
            return false
        }
        let next = BoardEdgeGlowPresetSnapshot(
            level: snapshot.level,
            pulseOnBestScore: enabled,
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
        let next = BoardEdgeGlowPresetSnapshot(
            level: snapshot.level,
            pulseOnBestScore: snapshot.pulseOnBestScore,
            dimInLowPowerMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardEdgeGlowPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardEdgeGlowPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardEdgeGlowPresetError {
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

public enum BoardEdgeGlowPresetVisualState: Equatable, Sendable {
    case off
    case soft
    case vibrant
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardEdgeGlowPresetCardView: View {
    public let snapshot: BoardEdgeGlowPresetSnapshot
    public let onSelectLevel: ((BoardEdgeGlowLevel) -> Void)?
    public let onTogglePulseOnBestScore: (() -> Void)?
    public let onToggleDimInLowPowerMode: (() -> Void)?

    public init(
        snapshot: BoardEdgeGlowPresetSnapshot,
        onSelectLevel: ((BoardEdgeGlowLevel) -> Void)? = nil,
        onTogglePulseOnBestScore: (() -> Void)? = nil,
        onToggleDimInLowPowerMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectLevel = onSelectLevel
        self.onTogglePulseOnBestScore = onTogglePulseOnBestScore
        self.onToggleDimInLowPowerMode = onToggleDimInLowPowerMode
    }

    public var visualState: BoardEdgeGlowPresetVisualState {
        switch snapshot.level {
        case .off:
            return .off
        case .gentle:
            return .soft
        case .vivid, .bright:
            return .vibrant
        }
    }

    public var bestPulseButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Best Pulse: Disabled"
        }
        return snapshot.pulseOnBestScore ? "Best Pulse: On" : "Best Pulse: Off"
    }

    public var powerSafeButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Power Safe: Disabled"
        }
        return snapshot.dimInLowPowerMode ? "Power Safe: On" : "Power Safe: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board edge glow: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.pulseOnBestScore {
            parts.append("Pulses on new best score")
        }
        if snapshot.dimInLowPowerMode {
            parts.append("Dimmed in low power mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Edge Glow")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardEdgeGlowLevel.allCases, id: \.self) { level in
                    Button(action: { onSelectLevel?(level) }) {
                        Text(level.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onTogglePulseOnBestScore?() }) {
                    Text(bestPulseButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleDimInLowPowerMode?() }) {
                    Text(powerSafeButtonLabel)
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
public struct BoardEdgeGlowPresetErrorBannerView: View {
    public let error: BoardEdgeGlowPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardEdgeGlowPresetError, onReset: (() -> Void)? = nil) {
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
