import Foundation

public enum PorcelainBellPitch: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case alto
    case soprano
    case harmonic

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .alto:
            return "Alto"
        case .soprano:
            return "Soprano"
        case .harmonic:
            return "Harmonic"
        }
    }

    public var baseFrequencyHz: Double {
        switch self {
        case .alto:
            return 523.25
        case .soprano:
            return 659.25
        case .harmonic:
            return 783.99
        }
    }
}

public enum PorcelainChimeAudioBounds {
    public static let minVolume: Double = 0.0
    public static let maxVolume: Double = 1.0
    public static let defaultVolume: Double = 0.60

    public static let minDecaySeconds: Double = 0.2
    public static let maxDecaySeconds: Double = 3.0
    public static let defaultDecaySeconds: Double = 1.1

    public static let defaultBellPitch: PorcelainBellPitch = .alto
    public static let defaultMuteDuringFocusEnabled: Bool = false

    public static let maxComboStep: Int = 12
    public static let maxChainDepth: Int = 8

    public static func isValidVolume(_ value: Double) -> Bool {
        value.isFinite && value >= minVolume && value <= maxVolume
    }

    public static func clampVolume(_ value: Double) -> Double {
        guard value.isFinite else { return defaultVolume }
        let clamped = min(max(value, minVolume), maxVolume)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidDecaySeconds(_ value: Double) -> Bool {
        value.isFinite && value >= minDecaySeconds && value <= maxDecaySeconds
    }

    public static func clampDecaySeconds(_ value: Double) -> Double {
        guard value.isFinite else { return defaultDecaySeconds }
        let clamped = min(max(value, minDecaySeconds), maxDecaySeconds)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct PorcelainChimeAudioPreferencesSnapshot: Codable, Equatable, Sendable {
    public var bellPitch: PorcelainBellPitch
    public var volume: Double
    public var decaySeconds: Double
    public var muteDuringFocusEnabled: Bool

    public static let `default` = PorcelainChimeAudioPreferencesSnapshot(
        bellPitch: PorcelainChimeAudioBounds.defaultBellPitch,
        volume: PorcelainChimeAudioBounds.defaultVolume,
        decaySeconds: PorcelainChimeAudioBounds.defaultDecaySeconds,
        muteDuringFocusEnabled: PorcelainChimeAudioBounds.defaultMuteDuringFocusEnabled
    )

    public init(
        bellPitch: PorcelainBellPitch = PorcelainChimeAudioBounds.defaultBellPitch,
        volume: Double = PorcelainChimeAudioBounds.defaultVolume,
        decaySeconds: Double = PorcelainChimeAudioBounds.defaultDecaySeconds,
        muteDuringFocusEnabled: Bool = PorcelainChimeAudioBounds.defaultMuteDuringFocusEnabled
    ) {
        self.bellPitch = bellPitch
        self.volume = PorcelainChimeAudioBounds.clampVolume(volume)
        self.decaySeconds = PorcelainChimeAudioBounds.clampDecaySeconds(decaySeconds)
        self.muteDuringFocusEnabled = muteDuringFocusEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case bellPitch
        case volume
        case decaySeconds
        case muteDuringFocusEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedPitch = try container.decode(PorcelainBellPitch.self, forKey: .bellPitch)
        let decodedVolume = try container.decode(Double.self, forKey: .volume)
        let decodedDecay = try container.decode(Double.self, forKey: .decaySeconds)
        let decodedMute = try container.decode(Bool.self, forKey: .muteDuringFocusEnabled)

        guard PorcelainChimeAudioBounds.isValidVolume(decodedVolume) else {
            throw DecodingError.dataCorruptedError(
                forKey: .volume,
                in: container,
                debugDescription: "volume must be finite and within [0.0, 1.0]."
            )
        }
        guard PorcelainChimeAudioBounds.isValidDecaySeconds(decodedDecay) else {
            throw DecodingError.dataCorruptedError(
                forKey: .decaySeconds,
                in: container,
                debugDescription: "decaySeconds must be finite and within [0.2, 3.0]."
            )
        }

        self.bellPitch = decodedPitch
        self.volume = decodedVolume == 0.0 ? 0.0 : decodedVolume
        self.decaySeconds = decodedDecay == 0.0 ? 0.0 : decodedDecay
        self.muteDuringFocusEnabled = decodedMute
    }

    public func validated() -> PorcelainChimeAudioPreferencesSnapshot {
        PorcelainChimeAudioPreferencesSnapshot(
            bellPitch: bellPitch,
            volume: volume,
            decaySeconds: decaySeconds,
            muteDuringFocusEnabled: muteDuringFocusEnabled
        )
    }

    public func effectiveGain(comboStep: Int, isFocusActive: Bool) -> Double {
        if muteDuringFocusEnabled && isFocusActive {
            return 0.0
        }
        guard volume.isFinite, volume > 0.0 else { return 0.0 }
        let boundedStep = min(max(comboStep, 0), PorcelainChimeAudioBounds.maxComboStep)
        let multiplier = 1.0 + Double(boundedStep) * 0.04
        let raw = volume * multiplier
        guard raw.isFinite else { return 0.0 }
        let clamped = min(max(raw, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func resonanceFrequencyHz(chainDepth: Int) -> Double {
        let boundedDepth = min(max(chainDepth, 0), PorcelainChimeAudioBounds.maxChainDepth)
        let ratio = pow(2.0, Double(boundedDepth) / 12.0)
        let result = bellPitch.baseFrequencyHz * ratio
        guard result.isFinite, result > 0.0 else { return bellPitch.baseFrequencyHz }
        return result
    }
}

public enum PorcelainChimeAudioPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol PorcelainChimeAudioPreferencesStore: Sendable {
    func load() -> Result<PorcelainChimeAudioPreferencesSnapshot, PorcelainChimeAudioPreferencesError>
    func save(_ snapshot: PorcelainChimeAudioPreferencesSnapshot) -> Result<Void, PorcelainChimeAudioPreferencesError>
    func clear() -> Result<Void, PorcelainChimeAudioPreferencesError>
}

public final class InMemoryPorcelainChimeAudioPreferencesStore: PorcelainChimeAudioPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: PorcelainChimeAudioPreferencesSnapshot
    private var forcedSaveError: PorcelainChimeAudioPreferencesError?
    private var forcedLoadError: PorcelainChimeAudioPreferencesError?

    public init(initial: PorcelainChimeAudioPreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: PorcelainChimeAudioPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: PorcelainChimeAudioPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<PorcelainChimeAudioPreferencesSnapshot, PorcelainChimeAudioPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: PorcelainChimeAudioPreferencesSnapshot) -> Result<Void, PorcelainChimeAudioPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, PorcelainChimeAudioPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsPorcelainChimeAudioPreferencesStore: PorcelainChimeAudioPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.porcelainChimeAudioPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsPorcelainChimeAudioPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<PorcelainChimeAudioPreferencesSnapshot, PorcelainChimeAudioPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(PorcelainChimeAudioPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: PorcelainChimeAudioPreferencesSnapshot) -> Result<Void, PorcelainChimeAudioPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, PorcelainChimeAudioPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class PorcelainChimeAudioPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: PorcelainChimeAudioPreferencesSnapshot
    @Published public private(set) var error: PorcelainChimeAudioPreferencesError?

    private let store: any PorcelainChimeAudioPreferencesStore

    public init(store: any PorcelainChimeAudioPreferencesStore = UserDefaultsPorcelainChimeAudioPreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded.validated()
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    public func setBellPitch(_ pitch: PorcelainBellPitch) {
        var next = snapshot
        next.bellPitch = pitch
        apply(next)
    }

    public func setVolume(_ volume: Double) {
        var next = snapshot
        next.volume = PorcelainChimeAudioBounds.clampVolume(volume)
        apply(next)
    }

    public func setDecaySeconds(_ seconds: Double) {
        var next = snapshot
        next.decaySeconds = PorcelainChimeAudioBounds.clampDecaySeconds(seconds)
        apply(next)
    }

    public func setMuteDuringFocusEnabled(_ enabled: Bool) {
        var next = snapshot
        next.muteDuringFocusEnabled = enabled
        apply(next)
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

    private func apply(_ candidate: PorcelainChimeAudioPreferencesSnapshot) {
        let validated = candidate.validated()
        guard validated != snapshot else {
            return
        }
        switch store.save(validated) {
        case .success:
            snapshot = validated
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct PorcelainChimeAudioErrorBannerView: View {
    public let error: PorcelainChimeAudioPreferencesError
    public let onDismiss: () -> Void

    public init(error: PorcelainChimeAudioPreferencesError, onDismiss: @escaping () -> Void) {
        self.error = error
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack {
            Text(message)
                .font(.footnote)
                .foregroundStyle(.red)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
        .background(Color.red.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var message: String {
        switch error {
        case .corruptedData:
            return "Saved porcelain chime audio settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save porcelain chime audio settings: \(reason)"
        }
    }
}

public struct PorcelainChimeAudioCardView: View {
    @ObservedObject public var controller: PorcelainChimeAudioPreferencesController

    public init(controller: PorcelainChimeAudioPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Porcelain Chime Audio")
                .font(.headline)

            if let error = controller.error {
                PorcelainChimeAudioErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Bell Pitch",
                selection: Binding(
                    get: { controller.snapshot.bellPitch },
                    set: { controller.setBellPitch($0) }
                )
            ) {
                ForEach(PorcelainBellPitch.allCases) { pitch in
                    Text(pitch.displayName).tag(pitch)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Volume: \(Int((controller.snapshot.volume * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.volume },
                        set: { controller.setVolume($0) }
                    ),
                    in: PorcelainChimeAudioBounds.minVolume...PorcelainChimeAudioBounds.maxVolume
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Decay: \(String(format: "%.2fs", controller.snapshot.decaySeconds))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.decaySeconds },
                        set: { controller.setDecaySeconds($0) }
                    ),
                    in: PorcelainChimeAudioBounds.minDecaySeconds...PorcelainChimeAudioBounds.maxDecaySeconds
                )
            }

            Toggle(
                "Mute During Focus Mode",
                isOn: Binding(
                    get: { controller.snapshot.muteDuringFocusEnabled },
                    set: { controller.setMuteDuringFocusEnabled($0) }
                )
            )

            Button("Reset Chime Defaults") {
                controller.reset()
            }
            .buttonStyle(.borderless)
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
#endif
