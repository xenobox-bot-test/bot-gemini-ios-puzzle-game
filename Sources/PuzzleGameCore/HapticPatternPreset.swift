import Foundation

public enum HapticPatternProfile: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case soft
    case crisp
    case punchy

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .soft:
            return "Soft"
        case .crisp:
            return "Crisp"
        case .punchy:
            return "Punchy"
        }
    }

    public var intensityScale: Double {
        switch self {
        case .off:
            return 0.0
        case .soft:
            return 0.35
        case .crisp:
            return 0.70
        case .punchy:
            return 1.0
        }
    }
}

public struct HapticPatternPresetSnapshot: Codable, Equatable, Sendable {
    public let profile: HapticPatternProfile
    public let vibrateOnMerge: Bool
    public let vibrateOnBoundaryBump: Bool

    public init(
        profile: HapticPatternProfile = .crisp,
        vibrateOnMerge: Bool = true,
        vibrateOnBoundaryBump: Bool = false
    ) {
        self.profile = profile
        self.vibrateOnMerge = vibrateOnMerge
        self.vibrateOnBoundaryBump = vibrateOnBoundaryBump
    }

    public var isActive: Bool {
        profile != .off && (vibrateOnMerge || vibrateOnBoundaryBump)
    }

    public var statusLabel: String {
        guard profile != .off else {
            return "Off"
        }
        var triggers: [String] = []
        if vibrateOnMerge {
            triggers.append("merge")
        }
        if vibrateOnBoundaryBump {
            triggers.append("bump")
        }
        guard !triggers.isEmpty else {
            return "\(profile.displayName) (none)"
        }
        return "\(profile.displayName) (\(triggers.joined(separator: ", ")))"
    }
}

public enum HapticPatternPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Haptic pattern preset data could not be loaded."
        case .saveFailed:
            return "Haptic pattern preset data could not be saved."
        }
    }
}

public protocol HapticPatternPresetStore {
    func load() throws -> HapticPatternPresetSnapshot
    func save(_ snapshot: HapticPatternPresetSnapshot) throws
    func clear()
}

public final class InMemoryHapticPatternPresetStore: HapticPatternPresetStore {
    private var snapshot: HapticPatternPresetSnapshot

    public init(initialSnapshot: HapticPatternPresetSnapshot = HapticPatternPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> HapticPatternPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: HapticPatternPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = HapticPatternPresetSnapshot()
    }
}

public final class UserDefaultsHapticPatternPresetStore: HapticPatternPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.haptic_pattern_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> HapticPatternPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return HapticPatternPresetSnapshot()
        }
        do {
            return try decoder.decode(HapticPatternPresetSnapshot.self, from: data)
        } catch {
            throw HapticPatternPresetError.corruptedData
        }
    }

    public func save(_ snapshot: HapticPatternPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw HapticPatternPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class HapticPatternPresetController {
    private let store: HapticPatternPresetStore
    public private(set) var snapshot: HapticPatternPresetSnapshot
    public private(set) var lastError: HapticPatternPresetError?

    public init(store: HapticPatternPresetStore = InMemoryHapticPatternPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as HapticPatternPresetError {
            self.snapshot = HapticPatternPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = HapticPatternPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectProfile(_ profile: HapticPatternProfile) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.profile != profile else {
            return false
        }
        return persist(HapticPatternPresetSnapshot(
            profile: profile,
            vibrateOnMerge: snapshot.vibrateOnMerge,
            vibrateOnBoundaryBump: snapshot.vibrateOnBoundaryBump
        ))
    }

    @discardableResult
    public func setVibrateOnMerge(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.profile != .off else {
            return false
        }
        guard snapshot.vibrateOnMerge != enabled else {
            return false
        }
        return persist(HapticPatternPresetSnapshot(
            profile: snapshot.profile,
            vibrateOnMerge: enabled,
            vibrateOnBoundaryBump: snapshot.vibrateOnBoundaryBump
        ))
    }

    @discardableResult
    public func setVibrateOnBoundaryBump(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.profile != .off else {
            return false
        }
        guard snapshot.vibrateOnBoundaryBump != enabled else {
            return false
        }
        return persist(HapticPatternPresetSnapshot(
            profile: snapshot.profile,
            vibrateOnMerge: snapshot.vibrateOnMerge,
            vibrateOnBoundaryBump: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = HapticPatternPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: HapticPatternPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as HapticPatternPresetError {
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
public enum HapticPatternPresetVisualState: Equatable, Sendable {
    case inactive
    case active
    case strong
}

@available(macOS 11.0, iOS 14.0, *)
public struct HapticPatternPresetCardView: View {
    public let snapshot: HapticPatternPresetSnapshot
    public let onSelectProfile: ((HapticPatternProfile) -> Void)?
    public let onToggleMergeHaptic: (() -> Void)?
    public let onToggleBoundaryBumpHaptic: (() -> Void)?

    public init(
        snapshot: HapticPatternPresetSnapshot,
        onSelectProfile: ((HapticPatternProfile) -> Void)? = nil,
        onToggleMergeHaptic: (() -> Void)? = nil,
        onToggleBoundaryBumpHaptic: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectProfile = onSelectProfile
        self.onToggleMergeHaptic = onToggleMergeHaptic
        self.onToggleBoundaryBumpHaptic = onToggleBoundaryBumpHaptic
    }

    public var visualState: HapticPatternPresetVisualState {
        guard snapshot.isActive else {
            return .inactive
        }
        return snapshot.profile == .punchy ? .strong : .active
    }

    public var mergeButtonLabel: String {
        guard snapshot.profile != .off else {
            return "Merge: Disabled"
        }
        return snapshot.vibrateOnMerge ? "Merge: On" : "Merge: Off"
    }

    public var bumpButtonLabel: String {
        guard snapshot.profile != .off else {
            return "Bump: Disabled"
        }
        return snapshot.vibrateOnBoundaryBump ? "Bump: On" : "Bump: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Haptic pattern: \(snapshot.statusLabel)"]
        guard snapshot.profile != .off else {
            return parts[0]
        }
        if snapshot.vibrateOnMerge {
            parts.append("Merge vibration enabled")
        }
        if snapshot.vibrateOnBoundaryBump {
            parts.append("Boundary bump vibration enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Haptic Pattern")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(HapticPatternProfile.allCases, id: \.self) { profile in
                    Button(action: { onSelectProfile?(profile) }) {
                        Text(profile.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleMergeHaptic?() }) {
                    Text(mergeButtonLabel)
                        .font(.caption)
                }
                .disabled(snapshot.profile == .off)
                Button(action: { onToggleBoundaryBumpHaptic?() }) {
                    Text(bumpButtonLabel)
                        .font(.caption)
                }
                .disabled(snapshot.profile == .off)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct HapticPatternPresetErrorBannerView: View {
    public let error: HapticPatternPresetError
    public let onReset: (() -> Void)?

    public init(error: HapticPatternPresetError, onReset: (() -> Void)? = nil) {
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
