import Foundation

public enum TopazCueTheme: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case chime
    case marimba
    case bell

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .chime:
            return "Chime"
        case .marimba:
            return "Marimba"
        case .bell:
            return "Bell"
        }
    }

    public var gainMultiplier: Double {
        switch self {
        case .chime:
            return 1.0
        case .marimba:
            return 0.92
        case .bell:
            return 1.08
        }
    }
}

public enum TopazSoundCueBounds {
    public static let minCueVolume: Double = 0.0
    public static let maxCueVolume: Double = 1.0
    public static let defaultCueVolume: Double = 0.75
    public static let maxEffectiveGain: Double = 1.2

    public static let minPitchShift: Double = -4.0
    public static let maxPitchShift: Double = 4.0
    public static let defaultPitchShift: Double = 0.0

    public static let minIntensity: Double = 0.0
    public static let maxIntensity: Double = 2.0

    public static let defaultCueTheme: TopazCueTheme = .chime
    public static let defaultMuteDuringCallsEnabled: Bool = true

    public static func isValidCueVolume(_ value: Double) -> Bool {
        value.isFinite && value >= minCueVolume && value <= maxCueVolume
    }

    public static func clampCueVolume(_ value: Double) -> Double {
        guard value.isFinite else { return defaultCueVolume }
        let clamped = min(max(value, minCueVolume), maxCueVolume)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidPitchShift(_ value: Double) -> Bool {
        value.isFinite && value >= minPitchShift && value <= maxPitchShift
    }

    public static func clampPitchShift(_ value: Double) -> Double {
        guard value.isFinite else { return defaultPitchShift }
        let clamped = min(max(value, minPitchShift), maxPitchShift)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct TopazSoundCuePreferencesSnapshot: Codable, Equatable, Sendable {
    public var cueTheme: TopazCueTheme
    public var cueVolume: Double
    public var pitchShift: Double
    public var muteDuringCallsEnabled: Bool

    public static let `default` = TopazSoundCuePreferencesSnapshot(
        cueTheme: TopazSoundCueBounds.defaultCueTheme,
        cueVolume: TopazSoundCueBounds.defaultCueVolume,
        pitchShift: TopazSoundCueBounds.defaultPitchShift,
        muteDuringCallsEnabled: TopazSoundCueBounds.defaultMuteDuringCallsEnabled
    )

    public init(
        cueTheme: TopazCueTheme = TopazSoundCueBounds.defaultCueTheme,
        cueVolume: Double = TopazSoundCueBounds.defaultCueVolume,
        pitchShift: Double = TopazSoundCueBounds.defaultPitchShift,
        muteDuringCallsEnabled: Bool = TopazSoundCueBounds.defaultMuteDuringCallsEnabled
    ) {
        self.cueTheme = cueTheme
        self.cueVolume = TopazSoundCueBounds.clampCueVolume(cueVolume)
        self.pitchShift = TopazSoundCueBounds.clampPitchShift(pitchShift)
        self.muteDuringCallsEnabled = muteDuringCallsEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case cueTheme
        case cueVolume
        case pitchShift
        case muteDuringCallsEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedTheme = try container.decode(TopazCueTheme.self, forKey: .cueTheme)
        let decodedVolume = try container.decode(Double.self, forKey: .cueVolume)
        let decodedPitch = try container.decode(Double.self, forKey: .pitchShift)
        let decodedMute = try container.decode(Bool.self, forKey: .muteDuringCallsEnabled)

        guard TopazSoundCueBounds.isValidCueVolume(decodedVolume) else {
            throw DecodingError.dataCorruptedError(
                forKey: .cueVolume,
                in: container,
                debugDescription: "cueVolume must be finite and within [0.0, 1.0]."
            )
        }
        guard TopazSoundCueBounds.isValidPitchShift(decodedPitch) else {
            throw DecodingError.dataCorruptedError(
                forKey: .pitchShift,
                in: container,
                debugDescription: "pitchShift must be finite and within [-4.0, 4.0]."
            )
        }

        self.cueTheme = decodedTheme
        self.cueVolume = decodedVolume == 0.0 ? 0.0 : decodedVolume
        self.pitchShift = decodedPitch == 0.0 ? 0.0 : decodedPitch
        self.muteDuringCallsEnabled = decodedMute
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(cueTheme, forKey: .cueTheme)
        try container.encode(cueVolume == 0.0 ? 0.0 : cueVolume, forKey: .cueVolume)
        try container.encode(pitchShift == 0.0 ? 0.0 : pitchShift, forKey: .pitchShift)
        try container.encode(muteDuringCallsEnabled, forKey: .muteDuringCallsEnabled)
    }

    public func effectiveCueGain(intensity: Double, isCallActive: Bool) -> Double {
        if muteDuringCallsEnabled && isCallActive {
            return 0.0
        }
        let baseVolume = TopazSoundCueBounds.clampCueVolume(cueVolume)
        let safeIntensity: Double
        if intensity == .infinity {
            safeIntensity = TopazSoundCueBounds.maxIntensity
        } else if intensity == -.infinity {
            safeIntensity = TopazSoundCueBounds.minIntensity
        } else if intensity.isFinite {
            safeIntensity = min(max(intensity, TopazSoundCueBounds.minIntensity), TopazSoundCueBounds.maxIntensity)
        } else {
            safeIntensity = 0.0
        }
        let raw = baseVolume * cueTheme.gainMultiplier * (0.5 + safeIntensity * 0.25)
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(raw, TopazSoundCueBounds.maxEffectiveGain)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func shouldPlayCue(isCallActive: Bool, isSystemMuted: Bool) -> Bool {
        guard !isSystemMuted else {
            return false
        }
        if muteDuringCallsEnabled && isCallActive {
            return false
        }
        let safeVolume = TopazSoundCueBounds.clampCueVolume(cueVolume)
        return safeVolume > 0.0
    }
}

public enum TopazSoundCuePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved sound cue preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save sound cue preferences: \(reason)"
        }
    }
}

public protocol TopazSoundCuePreferencesStore: Sendable {
    func load() -> Result<TopazSoundCuePreferencesSnapshot, TopazSoundCuePreferencesError>
    func save(_ snapshot: TopazSoundCuePreferencesSnapshot) -> Result<Void, TopazSoundCuePreferencesError>
    func clear() -> Result<Void, TopazSoundCuePreferencesError>
}

public final class UserDefaultsTopazSoundCuePreferencesStore: TopazSoundCuePreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.topazSoundCuePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsTopazSoundCuePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<TopazSoundCuePreferencesSnapshot, TopazSoundCuePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(TopazSoundCuePreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: TopazSoundCuePreferencesSnapshot) -> Result<Void, TopazSoundCuePreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, TopazSoundCuePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryTopazSoundCuePreferencesStore: TopazSoundCuePreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: TopazSoundCuePreferencesSnapshot?
    private var forcedLoadError: TopazSoundCuePreferencesError?
    private var forcedSaveError: TopazSoundCuePreferencesError?

    public init(initialSnapshot: TopazSoundCuePreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: TopazSoundCuePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: TopazSoundCuePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<TopazSoundCuePreferencesSnapshot, TopazSoundCuePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: TopazSoundCuePreferencesSnapshot) -> Result<Void, TopazSoundCuePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, TopazSoundCuePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        snapshot = nil
        return .success(())
    }
}

#if canImport(Combine) && canImport(SwiftUI)
import Combine
import SwiftUI

@MainActor
public final class TopazSoundCuePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: TopazSoundCuePreferencesSnapshot
    @Published public private(set) var error: TopazSoundCuePreferencesError?

    private let store: TopazSoundCuePreferencesStore

    public init(store: TopazSoundCuePreferencesStore = UserDefaultsTopazSoundCuePreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    public func setCueTheme(_ theme: TopazCueTheme) {
        var next = snapshot
        next.cueTheme = theme
        persist(next)
    }

    public func setCueVolume(_ volume: Double) {
        var next = snapshot
        next.cueVolume = TopazSoundCueBounds.clampCueVolume(volume)
        persist(next)
    }

    public func setPitchShift(_ pitch: Double) {
        var next = snapshot
        next.pitchShift = TopazSoundCueBounds.clampPitchShift(pitch)
        persist(next)
    }

    public func setMuteDuringCallsEnabled(_ enabled: Bool) {
        var next = snapshot
        next.muteDuringCallsEnabled = enabled
        persist(next)
    }

    public func reset() {
        switch store.clear() {
        case .success:
            snapshot = .default
            error = nil
        case .failure(let clearError):
            error = clearError
        }
    }

    public func dismissError() {
        error = nil
    }

    private func persist(_ next: TopazSoundCuePreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct TopazSoundCueErrorBannerView: View {
    public let error: TopazSoundCuePreferencesError
    public let onDismiss: () -> Void

    public init(error: TopazSoundCuePreferencesError, onDismiss: @escaping () -> Void) {
        self.error = error
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack {
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote)
        }
        .padding(8)
        .background(Color.red.opacity(0.1))
        .cornerRadius(8)
    }
}

public struct TopazSoundCuePreferencesCardView: View {
    @ObservedObject public var controller: TopazSoundCuePreferencesController

    public init(controller: TopazSoundCuePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Sound Cues")
                .font(.headline)

            if let error = controller.error {
                TopazSoundCueErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Theme",
                selection: Binding(
                    get: { controller.snapshot.cueTheme },
                    set: { controller.setCueTheme($0) }
                )
            ) {
                ForEach(TopazCueTheme.allCases) { theme in
                    Text(theme.displayName).tag(theme)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Volume: \(Int((controller.snapshot.cueVolume * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.cueVolume },
                        set: { controller.setCueVolume($0) }
                    ),
                    in: TopazSoundCueBounds.minCueVolume...TopazSoundCueBounds.maxCueVolume
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Pitch Shift: %+.1f st", controller.snapshot.pitchShift))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.pitchShift },
                        set: { controller.setPitchShift($0) }
                    ),
                    in: TopazSoundCueBounds.minPitchShift...TopazSoundCueBounds.maxPitchShift
                )
            }

            Toggle(
                "Mute During Calls",
                isOn: Binding(
                    get: { controller.snapshot.muteDuringCallsEnabled },
                    set: { controller.setMuteDuringCallsEnabled($0) }
                )
            )

            Button("Reset to Default") {
                controller.reset()
            }
            .font(.subheadline)
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
    }
}
#endif
