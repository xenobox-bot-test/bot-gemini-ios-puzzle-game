import Foundation

public enum VictoryConfettiOption: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case classic
    case burst
    case gold

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .classic:
            return "Classic"
        case .burst:
            return "Burst"
        case .gold:
            return "Gold"
        }
    }

    public var baseParticleCount: Int {
        switch self {
        case .off:
            return 0
        case .classic:
            return 40
        case .burst:
            return 80
        case .gold:
            return 60
        }
    }
}

public struct VictoryConfettiPresetSnapshot: Codable, Equatable, Sendable {
    public let style: VictoryConfettiOption
    public let reduceInLowPowerMode: Bool
    public let respectReduceMotion: Bool

    public init(
        style: VictoryConfettiOption = .classic,
        reduceInLowPowerMode: Bool = true,
        respectReduceMotion: Bool = true
    ) {
        self.style = style
        self.reduceInLowPowerMode = reduceInLowPowerMode
        self.respectReduceMotion = respectReduceMotion
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveParticleCount(
        isLowPowerMode: Bool = false,
        isReduceMotionEnabled: Bool = false
    ) -> Int {
        guard isEnabled else {
            return 0
        }
        if respectReduceMotion && isReduceMotionEnabled {
            return 0
        }
        if reduceInLowPowerMode && isLowPowerMode {
            return max(style.baseParticleCount / 2, 1)
        }
        return style.baseParticleCount
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var flags: [String] = []
        if reduceInLowPowerMode {
            flags.append("eco")
        }
        if respectReduceMotion {
            flags.append("motion-safe")
        }
        guard !flags.isEmpty else {
            return style.displayName
        }
        return "\(style.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum VictoryConfettiPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Victory confetti settings could not be loaded."
        case .saveFailed:
            return "Victory confetti settings could not be saved."
        }
    }
}

public protocol VictoryConfettiPresetStore {
    func load() throws -> VictoryConfettiPresetSnapshot
    func save(_ snapshot: VictoryConfettiPresetSnapshot) throws
    func clear()
}

public final class InMemoryVictoryConfettiPresetStore: VictoryConfettiPresetStore {
    private var snapshot: VictoryConfettiPresetSnapshot

    public init(initialSnapshot: VictoryConfettiPresetSnapshot = VictoryConfettiPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> VictoryConfettiPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: VictoryConfettiPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = VictoryConfettiPresetSnapshot()
    }
}

public final class UserDefaultsVictoryConfettiPresetStore: VictoryConfettiPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.victory_confetti_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> VictoryConfettiPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return VictoryConfettiPresetSnapshot()
        }
        do {
            return try decoder.decode(VictoryConfettiPresetSnapshot.self, from: data)
        } catch {
            throw VictoryConfettiPresetError.corruptedData
        }
    }

    public func save(_ snapshot: VictoryConfettiPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw VictoryConfettiPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class VictoryConfettiPresetController {
    private let store: VictoryConfettiPresetStore
    public private(set) var snapshot: VictoryConfettiPresetSnapshot
    public private(set) var lastError: VictoryConfettiPresetError?

    public init(store: VictoryConfettiPresetStore = InMemoryVictoryConfettiPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as VictoryConfettiPresetError {
            self.snapshot = VictoryConfettiPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = VictoryConfettiPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: VictoryConfettiOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        return persist(VictoryConfettiPresetSnapshot(
            style: style,
            reduceInLowPowerMode: snapshot.reduceInLowPowerMode,
            respectReduceMotion: snapshot.respectReduceMotion
        ))
    }

    @discardableResult
    public func setReduceInLowPowerMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.reduceInLowPowerMode != enabled else {
            return false
        }
        return persist(VictoryConfettiPresetSnapshot(
            style: snapshot.style,
            reduceInLowPowerMode: enabled,
            respectReduceMotion: snapshot.respectReduceMotion
        ))
    }

    @discardableResult
    public func setRespectReduceMotion(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.respectReduceMotion != enabled else {
            return false
        }
        return persist(VictoryConfettiPresetSnapshot(
            style: snapshot.style,
            reduceInLowPowerMode: snapshot.reduceInLowPowerMode,
            respectReduceMotion: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = VictoryConfettiPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: VictoryConfettiPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as VictoryConfettiPresetError {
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
public enum VictoryConfettiPresetVisualState: Equatable, Sendable {
    case disabled
    case festive
    case grand
}

@available(macOS 11.0, iOS 14.0, *)
public struct VictoryConfettiPresetCardView: View {
    public let snapshot: VictoryConfettiPresetSnapshot
    public let onSelectStyle: ((VictoryConfettiOption) -> Void)?
    public let onToggleReduceInLowPowerMode: (() -> Void)?
    public let onToggleRespectReduceMotion: (() -> Void)?

    public init(
        snapshot: VictoryConfettiPresetSnapshot,
        onSelectStyle: ((VictoryConfettiOption) -> Void)? = nil,
        onToggleReduceInLowPowerMode: (() -> Void)? = nil,
        onToggleRespectReduceMotion: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleReduceInLowPowerMode = onToggleReduceInLowPowerMode
        self.onToggleRespectReduceMotion = onToggleRespectReduceMotion
    }

    public var visualState: VictoryConfettiPresetVisualState {
        switch snapshot.style {
        case .off:
            return .disabled
        case .classic:
            return .festive
        case .burst, .gold:
            return .grand
        }
    }

    public var ecoModeButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Eco Mode: Disabled"
        }
        return snapshot.reduceInLowPowerMode ? "Eco Mode: On" : "Eco Mode: Off"
    }

    public var motionSafeButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Motion Safe: Disabled"
        }
        return snapshot.respectReduceMotion ? "Motion Safe: On" : "Motion Safe: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Victory confetti: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.reduceInLowPowerMode {
            parts.append("Low power reduction enabled")
        }
        if snapshot.respectReduceMotion {
            parts.append("Reduce motion respected")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Victory Confetti")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(VictoryConfettiOption.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleReduceInLowPowerMode?() }) {
                    Text(ecoModeButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleRespectReduceMotion?() }) {
                    Text(motionSafeButtonLabel)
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
public struct VictoryConfettiPresetErrorBannerView: View {
    public let error: VictoryConfettiPresetError
    public let onReset: (() -> Void)?

    public init(error: VictoryConfettiPresetError, onReset: (() -> Void)? = nil) {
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
