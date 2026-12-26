import Foundation

public enum TurnHintDelayOption: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case fast
    case normal
    case relaxed

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .fast:
            return "Fast"
        case .normal:
            return "Normal"
        case .relaxed:
            return "Relaxed"
        }
    }

    public var baseDelaySeconds: Double {
        switch self {
        case .off:
            return 0.0
        case .fast:
            return 3.0
        case .normal:
            return 6.0
        case .relaxed:
            return 10.0
        }
    }
}

public struct TurnHintDelayPresetSnapshot: Codable, Equatable, Sendable {
    public let preset: TurnHintDelayOption
    public let shortenForBeginners: Bool
    public let pauseWhenIdleOverLimit: Bool

    public init(
        preset: TurnHintDelayOption = .normal,
        shortenForBeginners: Bool = true,
        pauseWhenIdleOverLimit: Bool = true
    ) {
        self.preset = preset
        self.shortenForBeginners = shortenForBeginners
        self.pauseWhenIdleOverLimit = pauseWhenIdleOverLimit
    }

    public var isEnabled: Bool {
        preset != .off
    }

    public func effectiveDelaySeconds(
        forIdleSeconds idleSeconds: Double = 0.0,
        isBeginnerMode: Bool = false
    ) -> Double {
        guard isEnabled, idleSeconds.isFinite, idleSeconds >= 0.0 else {
            return 0.0
        }
        if pauseWhenIdleOverLimit && idleSeconds >= 60.0 {
            return 0.0
        }
        var delay = preset.baseDelaySeconds
        if shortenForBeginners && isBeginnerMode {
            delay *= 0.75
        }
        return delay
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var flags: [String] = []
        if shortenForBeginners {
            flags.append("beginner")
        }
        if pauseWhenIdleOverLimit {
            flags.append("idle-pause")
        }
        guard !flags.isEmpty else {
            return preset.displayName
        }
        return "\(preset.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum TurnHintDelayPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Turn hint delay settings could not be loaded."
        case .saveFailed:
            return "Turn hint delay settings could not be saved."
        }
    }
}

public protocol TurnHintDelayPresetStore {
    func load() throws -> TurnHintDelayPresetSnapshot
    func save(_ snapshot: TurnHintDelayPresetSnapshot) throws
    func clear()
}

public final class InMemoryTurnHintDelayPresetStore: TurnHintDelayPresetStore {
    private var snapshot: TurnHintDelayPresetSnapshot

    public init(initialSnapshot: TurnHintDelayPresetSnapshot = TurnHintDelayPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TurnHintDelayPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TurnHintDelayPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TurnHintDelayPresetSnapshot()
    }
}

public final class UserDefaultsTurnHintDelayPresetStore: TurnHintDelayPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.turn_hint_delay_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TurnHintDelayPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TurnHintDelayPresetSnapshot()
        }
        do {
            return try decoder.decode(TurnHintDelayPresetSnapshot.self, from: data)
        } catch {
            throw TurnHintDelayPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TurnHintDelayPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TurnHintDelayPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TurnHintDelayPresetController {
    private let store: TurnHintDelayPresetStore
    public private(set) var snapshot: TurnHintDelayPresetSnapshot
    public private(set) var lastError: TurnHintDelayPresetError?

    public init(store: TurnHintDelayPresetStore = InMemoryTurnHintDelayPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TurnHintDelayPresetError {
            self.snapshot = TurnHintDelayPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TurnHintDelayPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectPreset(_ preset: TurnHintDelayOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.preset != preset else {
            return false
        }
        return persist(TurnHintDelayPresetSnapshot(
            preset: preset,
            shortenForBeginners: snapshot.shortenForBeginners,
            pauseWhenIdleOverLimit: snapshot.pauseWhenIdleOverLimit
        ))
    }

    @discardableResult
    public func setShortenForBeginners(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.shortenForBeginners != enabled else {
            return false
        }
        return persist(TurnHintDelayPresetSnapshot(
            preset: snapshot.preset,
            shortenForBeginners: enabled,
            pauseWhenIdleOverLimit: snapshot.pauseWhenIdleOverLimit
        ))
    }

    @discardableResult
    public func setPauseWhenIdleOverLimit(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.pauseWhenIdleOverLimit != enabled else {
            return false
        }
        return persist(TurnHintDelayPresetSnapshot(
            preset: snapshot.preset,
            shortenForBeginners: snapshot.shortenForBeginners,
            pauseWhenIdleOverLimit: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = TurnHintDelayPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: TurnHintDelayPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as TurnHintDelayPresetError {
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
public enum TurnHintDelayPresetVisualState: Equatable, Sendable {
    case disabled
    case responsive
    case patient
}

@available(macOS 11.0, iOS 14.0, *)
public struct TurnHintDelayPresetCardView: View {
    public let snapshot: TurnHintDelayPresetSnapshot
    public let onSelectPreset: ((TurnHintDelayOption) -> Void)?
    public let onToggleShortenForBeginners: (() -> Void)?
    public let onTogglePauseWhenIdleOverLimit: (() -> Void)?

    public init(
        snapshot: TurnHintDelayPresetSnapshot,
        onSelectPreset: ((TurnHintDelayOption) -> Void)? = nil,
        onToggleShortenForBeginners: (() -> Void)? = nil,
        onTogglePauseWhenIdleOverLimit: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectPreset = onSelectPreset
        self.onToggleShortenForBeginners = onToggleShortenForBeginners
        self.onTogglePauseWhenIdleOverLimit = onTogglePauseWhenIdleOverLimit
    }

    public var visualState: TurnHintDelayPresetVisualState {
        switch snapshot.preset {
        case .off:
            return .disabled
        case .fast:
            return .responsive
        case .normal, .relaxed:
            return .patient
        }
    }

    public var beginnerButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Beginner: Disabled"
        }
        return snapshot.shortenForBeginners ? "Beginner: On" : "Beginner: Off"
    }

    public var idlePauseButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Idle Pause: Disabled"
        }
        return snapshot.pauseWhenIdleOverLimit ? "Idle Pause: On" : "Idle Pause: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Turn hint delay: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.shortenForBeginners {
            parts.append("Beginner boost enabled")
        }
        if snapshot.pauseWhenIdleOverLimit {
            parts.append("Idle limit pause enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Turn Hint Delay")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TurnHintDelayOption.allCases, id: \.self) { preset in
                    Button(action: { onSelectPreset?(preset) }) {
                        Text(preset.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleShortenForBeginners?() }) {
                    Text(beginnerButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onTogglePauseWhenIdleOverLimit?() }) {
                    Text(idlePauseButtonLabel)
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
public struct TurnHintDelayPresetErrorBannerView: View {
    public let error: TurnHintDelayPresetError
    public let onReset: (() -> Void)?

    public init(error: TurnHintDelayPresetError, onReset: (() -> Void)? = nil) {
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
