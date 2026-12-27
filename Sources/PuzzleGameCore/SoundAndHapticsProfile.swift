import Foundation

public enum HapticIntensityLevel: String, CaseIterable, Equatable, Codable, Sendable {
    case off
    case light
    case medium
    case strong

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .light:
            return "Light"
        case .medium:
            return "Medium"
        case .strong:
            return "Strong"
        }
    }

    public var strengthFactor: Double {
        switch self {
        case .off:
            return 0.0
        case .light:
            return 0.35
        case .medium:
            return 0.65
        case .strong:
            return 1.0
        }
    }
}

public enum FeedbackProfilePreset: String, CaseIterable, Equatable, Codable, Sendable {
    case classic
    case minimal
    case arcade
    case silent

    public var displayName: String {
        switch self {
        case .classic:
            return "Classic"
        case .minimal:
            return "Minimal"
        case .arcade:
            return "Arcade"
        case .silent:
            return "Silent"
        }
    }
}

public struct SoundAndHapticsProfileSnapshot: Equatable, Codable, Sendable {
    public static let currentSchemaVersion = 1

    public let schemaVersion: Int
    public private(set) var preset: FeedbackProfilePreset
    public private(set) var masterMuted: Bool
    public private(set) var sfxEnabled: Bool
    public private(set) var sfxVolume: Double
    public private(set) var hapticIntensity: HapticIntensityLevel

    public init(
        schemaVersion: Int = SoundAndHapticsProfileSnapshot.currentSchemaVersion,
        preset: FeedbackProfilePreset = .classic,
        masterMuted: Bool = false,
        sfxEnabled: Bool = true,
        sfxVolume: Double = 0.75,
        hapticIntensity: HapticIntensityLevel = .medium
    ) {
        self.schemaVersion = schemaVersion
        self.preset = preset
        self.masterMuted = masterMuted
        self.sfxEnabled = sfxEnabled
        self.sfxVolume = Self.clampVolume(sfxVolume)
        self.hapticIntensity = hapticIntensity
    }

    public var effectiveSfxVolume: Double {
        guard !masterMuted && sfxEnabled else {
            return 0.0
        }
        return sfxVolume
    }

    public var effectiveHapticsEnabled: Bool {
        !masterMuted && hapticIntensity != .off
    }

    public mutating func applyPreset(_ newPreset: FeedbackProfilePreset) {
        preset = newPreset
        switch newPreset {
        case .classic:
            masterMuted = false
            sfxEnabled = true
            sfxVolume = 0.75
            hapticIntensity = .medium
        case .minimal:
            masterMuted = false
            sfxEnabled = true
            sfxVolume = 0.35
            hapticIntensity = .light
        case .arcade:
            masterMuted = false
            sfxEnabled = true
            sfxVolume = 1.0
            hapticIntensity = .strong
        case .silent:
            masterMuted = true
            sfxEnabled = false
            sfxVolume = 0.0
            hapticIntensity = .off
        }
    }

    public mutating func setMasterMuted(_ muted: Bool) {
        masterMuted = muted
    }

    public mutating func setSfxEnabled(_ enabled: Bool) {
        sfxEnabled = enabled
    }

    public mutating func setSfxVolume(_ volume: Double) {
        sfxVolume = Self.clampVolume(volume)
    }

    public mutating func setHapticIntensity(_ level: HapticIntensityLevel) {
        hapticIntensity = level
    }

    private static func clampVolume(_ value: Double) -> Double {
        if value.isNaN || value.isInfinite {
            return 0.0
        }
        return min(1.0, max(0.0, value))
    }
}

public enum SoundAndHapticsProfileError: Error, Equatable, Sendable {
    case unsupportedSchemaVersion(Int)
    case corruptedData
    case invalidVolumeRange

    public var userFacingMessage: String {
        switch self {
        case .unsupportedSchemaVersion(let version):
            return "Saved sound profile uses an unsupported format (v\(version))."
        case .corruptedData:
            return "Saved sound and haptics profile could not be read."
        case .invalidVolumeRange:
            return "Volume must be between 0% and 100%."
        }
    }
}

public protocol SoundAndHapticsProfileStore {
    func load() throws -> SoundAndHapticsProfileSnapshot?
    func save(_ snapshot: SoundAndHapticsProfileSnapshot) throws
    func clear()
}

public final class InMemorySoundAndHapticsProfileStore: SoundAndHapticsProfileStore {
    private var stored: SoundAndHapticsProfileSnapshot?

    public init(initialSnapshot: SoundAndHapticsProfileSnapshot? = nil) {
        self.stored = initialSnapshot
    }

    public func load() throws -> SoundAndHapticsProfileSnapshot? {
        stored
    }

    public func save(_ snapshot: SoundAndHapticsProfileSnapshot) throws {
        stored = snapshot
    }

    public func clear() {
        stored = nil
    }
}

public final class UserDefaultsSoundAndHapticsProfileStore: SoundAndHapticsProfileStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.sound_haptics_profile.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> SoundAndHapticsProfileSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: SoundAndHapticsProfileSnapshot
        do {
            decoded = try decoder.decode(SoundAndHapticsProfileSnapshot.self, from: data)
        } catch {
            throw SoundAndHapticsProfileError.corruptedData
        }
        guard decoded.schemaVersion == SoundAndHapticsProfileSnapshot.currentSchemaVersion else {
            throw SoundAndHapticsProfileError.unsupportedSchemaVersion(decoded.schemaVersion)
        }
        return decoded
    }

    public func save(_ snapshot: SoundAndHapticsProfileSnapshot) throws {
        let data = try encoder.encode(snapshot)
        userDefaults.set(data, forKey: key)
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class SoundAndHapticsProfileController {
    private let store: SoundAndHapticsProfileStore
    public private(set) var snapshot: SoundAndHapticsProfileSnapshot
    public private(set) var lastError: SoundAndHapticsProfileError?

    public init(
        store: SoundAndHapticsProfileStore = UserDefaultsSoundAndHapticsProfileStore(),
        defaultPreset: FeedbackProfilePreset = .classic
    ) {
        self.store = store
        var fallback = SoundAndHapticsProfileSnapshot()
        fallback.applyPreset(defaultPreset)
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
            } else {
                self.snapshot = fallback
            }
            self.lastError = nil
        } catch let error as SoundAndHapticsProfileError {
            self.snapshot = fallback
            self.lastError = error
        } catch {
            self.snapshot = fallback
            self.lastError = .corruptedData
        }
    }

    public func selectPreset(_ preset: FeedbackProfilePreset) {
        guard lastError != .corruptedData else {
            return
        }
        var next = snapshot
        next.applyPreset(preset)
        guard next != snapshot else {
            return
        }
        persist(next)
    }

    public func setMasterMuted(_ muted: Bool) {
        guard lastError != .corruptedData else {
            return
        }
        var next = snapshot
        next.setMasterMuted(muted)
        guard next != snapshot else {
            return
        }
        persist(next)
    }

    public func setSfxEnabled(_ enabled: Bool) {
        guard lastError != .corruptedData else {
            return
        }
        var next = snapshot
        next.setSfxEnabled(enabled)
        guard next != snapshot else {
            return
        }
        persist(next)
    }

    @discardableResult
    public func updateSfxVolume(_ volume: Double) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard volume.isFinite && volume >= 0.0 && volume <= 1.0 else {
            lastError = .invalidVolumeRange
            return false
        }
        var next = snapshot
        next.setSfxVolume(volume)
        guard next != snapshot else {
            return false
        }
        return persist(next)
    }

    public func setHapticIntensity(_ level: HapticIntensityLevel) {
        guard lastError != .corruptedData else {
            return
        }
        var next = snapshot
        next.setHapticIntensity(level)
        guard next != snapshot else {
            return
        }
        persist(next)
    }

    public func reset(to preset: FeedbackProfilePreset = .classic) {
        store.clear()
        var fresh = SoundAndHapticsProfileSnapshot()
        fresh.applyPreset(preset)
        snapshot = fresh
        lastError = nil
    }

    @discardableResult
    private func persist(_ candidate: SoundAndHapticsProfileSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as SoundAndHapticsProfileError {
            lastError = error
            return false
        } catch {
            lastError = .corruptedData
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct SoundAndHapticsProfileCardView: View {
    public enum VisualState: Equatable, Sendable {
        case active
        case muted
    }

    public let snapshot: SoundAndHapticsProfileSnapshot
    public let onSelectPreset: ((FeedbackProfilePreset) -> Void)?
    public let onToggleMute: (() -> Void)?

    public init(
        snapshot: SoundAndHapticsProfileSnapshot,
        onSelectPreset: ((FeedbackProfilePreset) -> Void)? = nil,
        onToggleMute: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectPreset = onSelectPreset
        self.onToggleMute = onToggleMute
    }

    public var visualState: VisualState {
        snapshot.masterMuted ? .muted : .active
    }

    public var volumePercentageText: String {
        "\(Int((snapshot.effectiveSfxVolume * 100).rounded()))%"
    }

    public var statusSummary: String {
        if snapshot.masterMuted {
            return "Muted"
        }
        return "SFX \(volumePercentageText) · Haptics \(snapshot.hapticIntensity.displayName)"
    }

    public var accessibilitySummary: String {
        "Sound and haptics profile: \(snapshot.preset.displayName), \(statusSummary)"
    }

    public var accessibilityHint: String {
        snapshot.masterMuted
            ? "Use Unmute to restore audio and haptic feedback"
            : "Choose a feedback preset or Mute to silence audio"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(snapshot.preset.displayName, systemImage: snapshot.masterMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.primary)
                Spacer()
                Text(statusSummary)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.secondary)
                if let onToggleMute {
                    Button(snapshot.masterMuted ? "Unmute" : "Mute", action: onToggleMute)
                        .font(.caption.weight(.semibold))
                        .buttonStyle(PlainButtonStyle())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.accentColor.opacity(0.14))
                        .foregroundColor(.accentColor)
                        .clipShape(Capsule())
                        .accessibilityLabel(snapshot.masterMuted ? "Unmute sound and haptics" : "Mute sound and haptics")
                }
            }
            if let onSelectPreset {
                HStack(spacing: 6) {
                    ForEach(FeedbackProfilePreset.allCases, id: \.self) { preset in
                        Button(preset.displayName) {
                            onSelectPreset(preset)
                        }
                        .font(.caption2.weight(.semibold))
                        .buttonStyle(PlainButtonStyle())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            snapshot.preset == preset
                                ? Color.accentColor.opacity(0.22)
                                : Color.secondary.opacity(0.10)
                        )
                        .foregroundColor(snapshot.preset == preset ? .accentColor : .secondary)
                        .clipShape(Capsule())
                        .accessibilityLabel("Feedback preset \(preset.displayName)")
                    }
                }
            }
        }
        .padding(12)
        .background(visualState == .muted ? Color.orange.opacity(0.10) : Color.secondary.opacity(0.08))
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityHint(accessibilityHint)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct SoundAndHapticsProfileErrorBannerView: View {
    public let error: SoundAndHapticsProfileError
    public let onReset: (() -> Void)?

    public init(error: SoundAndHapticsProfileError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var accessibilitySummary: String {
        "Sound and haptics profile error: \(error.userFacingMessage)"
    }

    public var accessibilityHint: String {
        "Reset to restore default sound and haptics profile"
    }

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.subheadline.weight(.bold))
                .foregroundColor(.orange)
                .padding(6)
                .background(Color.orange.opacity(0.16))
                .clipShape(Circle())
                .accessibilityHidden(true)
            Text(error.userFacingMessage)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
            Spacer(minLength: 4)
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption.weight(.semibold))
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.orange.opacity(0.18))
                    .foregroundColor(.orange)
                    .clipShape(Capsule())
                    .accessibilityLabel("Reset sound and haptics profile")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color.orange.opacity(0.45), lineWidth: 1)
        )
        .cornerRadius(10)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityHint(accessibilityHint)
    }
}
#endif
