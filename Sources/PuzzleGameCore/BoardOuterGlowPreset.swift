import Foundation

public enum BoardOuterGlowIntensity: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case gentle
    case luminous
    case radiant

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .gentle:
            return "Gentle"
        case .luminous:
            return "Luminous"
        case .radiant:
            return "Radiant"
        }
    }

    public var radiusPoints: Double {
        switch self {
        case .off:
            return 0.0
        case .gentle:
            return 4.0
        case .luminous:
            return 9.0
        case .radiant:
            return 14.0
        }
    }
}

public struct BoardOuterGlowPresetSnapshot: Codable, Equatable, Sendable {
    public let intensity: BoardOuterGlowIntensity
    public let pulseOnCombo: Bool
    public let dimInLowPowerMode: Bool

    public init(
        intensity: BoardOuterGlowIntensity = .gentle,
        pulseOnCombo: Bool = true,
        dimInLowPowerMode: Bool = true
    ) {
        self.intensity = intensity
        self.pulseOnCombo = pulseOnCombo
        self.dimInLowPowerMode = dimInLowPowerMode
    }

    public var isEnabled: Bool {
        intensity != .off
    }

    public func effectiveRadiusPoints(isComboActive: Bool = false, lowPowerModeEnabled: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var radius = intensity.radiusPoints
        if pulseOnCombo && isComboActive {
            radius *= 1.3
        }
        if dimInLowPowerMode && lowPowerModeEnabled {
            radius *= 0.5
        }
        return radius
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if pulseOnCombo {
            suffixes.append("combo-pulse")
        }
        if dimInLowPowerMode {
            suffixes.append("power-dim")
        }
        if suffixes.isEmpty {
            return intensity.displayName
        }
        return "\(intensity.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardOuterGlowPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board outer glow preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board outer glow preset changes. Please try again."
        }
    }
}

public protocol BoardOuterGlowPresetStore {
    func load() throws -> BoardOuterGlowPresetSnapshot
    func save(_ snapshot: BoardOuterGlowPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardOuterGlowPresetStore: BoardOuterGlowPresetStore {
    private var snapshot: BoardOuterGlowPresetSnapshot

    public init(initialSnapshot: BoardOuterGlowPresetSnapshot = BoardOuterGlowPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardOuterGlowPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardOuterGlowPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardOuterGlowPresetSnapshot()
    }
}

public final class UserDefaultsBoardOuterGlowPresetStore: BoardOuterGlowPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_outer_glow_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardOuterGlowPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardOuterGlowPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardOuterGlowPresetSnapshot.self, from: data)
        } catch {
            throw BoardOuterGlowPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardOuterGlowPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardOuterGlowPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardOuterGlowPresetController {
    private let store: BoardOuterGlowPresetStore
    public private(set) var snapshot: BoardOuterGlowPresetSnapshot
    public private(set) var lastError: BoardOuterGlowPresetError?

    public init(store: BoardOuterGlowPresetStore = InMemoryBoardOuterGlowPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardOuterGlowPresetError {
            self.snapshot = BoardOuterGlowPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardOuterGlowPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectIntensity(_ intensity: BoardOuterGlowIntensity) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.intensity != intensity else {
            return false
        }
        let next = BoardOuterGlowPresetSnapshot(
            intensity: intensity,
            pulseOnCombo: snapshot.pulseOnCombo,
            dimInLowPowerMode: snapshot.dimInLowPowerMode
        )
        return persist(next)
    }

    @discardableResult
    public func setPulseOnCombo(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.pulseOnCombo != enabled else {
            return false
        }
        let next = BoardOuterGlowPresetSnapshot(
            intensity: snapshot.intensity,
            pulseOnCombo: enabled,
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
        let next = BoardOuterGlowPresetSnapshot(
            intensity: snapshot.intensity,
            pulseOnCombo: snapshot.pulseOnCombo,
            dimInLowPowerMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardOuterGlowPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardOuterGlowPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardOuterGlowPresetError {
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

public enum BoardOuterGlowPresetVisualState: Equatable, Sendable {
    case off
    case soft
    case glowing
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardOuterGlowPresetCardView: View {
    public let snapshot: BoardOuterGlowPresetSnapshot
    public let onSelectIntensity: ((BoardOuterGlowIntensity) -> Void)?
    public let onTogglePulseOnCombo: (() -> Void)?
    public let onToggleDimInLowPowerMode: (() -> Void)?

    public init(
        snapshot: BoardOuterGlowPresetSnapshot,
        onSelectIntensity: ((BoardOuterGlowIntensity) -> Void)? = nil,
        onTogglePulseOnCombo: (() -> Void)? = nil,
        onToggleDimInLowPowerMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectIntensity = onSelectIntensity
        self.onTogglePulseOnCombo = onTogglePulseOnCombo
        self.onToggleDimInLowPowerMode = onToggleDimInLowPowerMode
    }

    public var visualState: BoardOuterGlowPresetVisualState {
        switch snapshot.intensity {
        case .off:
            return .off
        case .gentle:
            return .soft
        case .luminous, .radiant:
            return .glowing
        }
    }

    public var comboPulseButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Combo Pulse: Disabled"
        }
        return snapshot.pulseOnCombo ? "Combo Pulse: On" : "Combo Pulse: Off"
    }

    public var powerDimButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Power Dim: Disabled"
        }
        return snapshot.dimInLowPowerMode ? "Power Dim: On" : "Power Dim: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board outer glow: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.pulseOnCombo {
            parts.append("Pulses during active combos")
        }
        if snapshot.dimInLowPowerMode {
            parts.append("Dimmed in low power mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Outer Glow")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardOuterGlowIntensity.allCases, id: \.self) { intensity in
                    Button(action: { onSelectIntensity?(intensity) }) {
                        Text(intensity.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onTogglePulseOnCombo?() }) {
                    Text(comboPulseButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleDimInLowPowerMode?() }) {
                    Text(powerDimButtonLabel)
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
public struct BoardOuterGlowPresetErrorBannerView: View {
    public let error: BoardOuterGlowPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardOuterGlowPresetError, onReset: (() -> Void)? = nil) {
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
