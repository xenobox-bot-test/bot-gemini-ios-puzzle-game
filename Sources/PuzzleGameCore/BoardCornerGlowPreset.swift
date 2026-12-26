import Foundation

public enum BoardCornerGlowIntensity: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case faint
    case warm
    case bright

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .faint:
            return "Faint"
        case .warm:
            return "Warm"
        case .bright:
            return "Bright"
        }
    }

    public var radiusPoints: Double {
        switch self {
        case .off:
            return 0.0
        case .faint:
            return 6.0
        case .warm:
            return 12.0
        case .bright:
            return 20.0
        }
    }
}

public struct BoardCornerGlowPresetSnapshot: Codable, Equatable, Sendable {
    public let intensity: BoardCornerGlowIntensity
    public let pulseOnNewBest: Bool
    public let disableInLowPowerMode: Bool

    public init(
        intensity: BoardCornerGlowIntensity = .faint,
        pulseOnNewBest: Bool = true,
        disableInLowPowerMode: Bool = true
    ) {
        self.intensity = intensity
        self.pulseOnNewBest = pulseOnNewBest
        self.disableInLowPowerMode = disableInLowPowerMode
    }

    public var isEnabled: Bool {
        intensity != .off
    }

    public func effectiveRadiusPoints(isNewBest: Bool = false, lowPowerModeEnabled: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if disableInLowPowerMode && lowPowerModeEnabled {
            return 0.0
        }
        if pulseOnNewBest && isNewBest {
            return intensity.radiusPoints * 1.25
        }
        return intensity.radiusPoints
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if pulseOnNewBest {
            suffixes.append("best-pulse")
        }
        if disableInLowPowerMode {
            suffixes.append("power-safe")
        }
        if suffixes.isEmpty {
            return intensity.displayName
        }
        return "\(intensity.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardCornerGlowPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board corner glow preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board corner glow preset changes. Please try again."
        }
    }
}

public protocol BoardCornerGlowPresetStore {
    func load() throws -> BoardCornerGlowPresetSnapshot
    func save(_ snapshot: BoardCornerGlowPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardCornerGlowPresetStore: BoardCornerGlowPresetStore {
    private var snapshot: BoardCornerGlowPresetSnapshot

    public init(initialSnapshot: BoardCornerGlowPresetSnapshot = BoardCornerGlowPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardCornerGlowPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardCornerGlowPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardCornerGlowPresetSnapshot()
    }
}

public final class UserDefaultsBoardCornerGlowPresetStore: BoardCornerGlowPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_corner_glow_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardCornerGlowPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardCornerGlowPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardCornerGlowPresetSnapshot.self, from: data)
        } catch {
            throw BoardCornerGlowPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardCornerGlowPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardCornerGlowPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardCornerGlowPresetController {
    private let store: BoardCornerGlowPresetStore
    public private(set) var snapshot: BoardCornerGlowPresetSnapshot
    public private(set) var lastError: BoardCornerGlowPresetError?

    public init(store: BoardCornerGlowPresetStore = InMemoryBoardCornerGlowPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardCornerGlowPresetError {
            self.snapshot = BoardCornerGlowPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardCornerGlowPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectIntensity(_ intensity: BoardCornerGlowIntensity) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.intensity != intensity else {
            return false
        }
        let next = BoardCornerGlowPresetSnapshot(
            intensity: intensity,
            pulseOnNewBest: snapshot.pulseOnNewBest,
            disableInLowPowerMode: snapshot.disableInLowPowerMode
        )
        return persist(next)
    }

    @discardableResult
    public func setPulseOnNewBest(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.pulseOnNewBest != enabled else {
            return false
        }
        let next = BoardCornerGlowPresetSnapshot(
            intensity: snapshot.intensity,
            pulseOnNewBest: enabled,
            disableInLowPowerMode: snapshot.disableInLowPowerMode
        )
        return persist(next)
    }

    @discardableResult
    public func setDisableInLowPowerMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.disableInLowPowerMode != enabled else {
            return false
        }
        let next = BoardCornerGlowPresetSnapshot(
            intensity: snapshot.intensity,
            pulseOnNewBest: snapshot.pulseOnNewBest,
            disableInLowPowerMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardCornerGlowPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardCornerGlowPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardCornerGlowPresetError {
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

public enum BoardCornerGlowPresetVisualState: Equatable, Sendable {
    case inactive
    case ambient
    case radiant
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardCornerGlowPresetCardView: View {
    public let snapshot: BoardCornerGlowPresetSnapshot
    public let onSelectIntensity: ((BoardCornerGlowIntensity) -> Void)?
    public let onTogglePulseOnNewBest: (() -> Void)?
    public let onToggleDisableInLowPowerMode: (() -> Void)?

    public init(
        snapshot: BoardCornerGlowPresetSnapshot,
        onSelectIntensity: ((BoardCornerGlowIntensity) -> Void)? = nil,
        onTogglePulseOnNewBest: (() -> Void)? = nil,
        onToggleDisableInLowPowerMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectIntensity = onSelectIntensity
        self.onTogglePulseOnNewBest = onTogglePulseOnNewBest
        self.onToggleDisableInLowPowerMode = onToggleDisableInLowPowerMode
    }

    public var visualState: BoardCornerGlowPresetVisualState {
        switch snapshot.intensity {
        case .off:
            return .inactive
        case .faint, .warm:
            return .ambient
        case .bright:
            return .radiant
        }
    }

    public var bestPulseButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Best Pulse: Disabled"
        }
        return snapshot.pulseOnNewBest ? "Best Pulse: On" : "Best Pulse: Off"
    }

    public var powerSafeButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Power-Safe: Disabled"
        }
        return snapshot.disableInLowPowerMode ? "Power-Safe: On" : "Power-Safe: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board corner glow: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.pulseOnNewBest {
            parts.append("Pulses on new best score")
        }
        if snapshot.disableInLowPowerMode {
            parts.append("Disabled in Low Power Mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Corner Glow")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardCornerGlowIntensity.allCases, id: \.self) { intensity in
                    Button(action: { onSelectIntensity?(intensity) }) {
                        Text(intensity.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onTogglePulseOnNewBest?() }) {
                    Text(bestPulseButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleDisableInLowPowerMode?() }) {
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
public struct BoardCornerGlowPresetErrorBannerView: View {
    public let error: BoardCornerGlowPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardCornerGlowPresetError, onReset: (() -> Void)? = nil) {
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
