import Foundation

public enum BrecciaPulseWaveform: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case sine
    case triangle
    case stepped

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .sine:
            return "Sine"
        case .triangle:
            return "Triangle"
        case .stepped:
            return "Stepped"
        }
    }

    public var intensityMultiplier: Double {
        switch self {
        case .sine:
            return 1.0
        case .triangle:
            return 0.9
        case .stepped:
            return 1.1
        }
    }
}

public enum BrecciaHintPulseBounds {
    public static let minPulseSpeedHz: Double = 0.5
    public static let maxPulseSpeedHz: Double = 3.0
    public static let defaultPulseSpeedHz: Double = 1.2

    public static let minGlowIntensity: Double = 0.1
    public static let maxGlowIntensity: Double = 1.0
    public static let defaultGlowIntensity: Double = 0.6

    public static let minIdleSeconds: Double = 0.0
    public static let maxIdleSeconds: Double = 30.0

    public static let defaultWaveform: BrecciaPulseWaveform = .sine
    public static let defaultRespectReduceMotionEnabled: Bool = true

    public static func isValidPulseSpeedHz(_ value: Double) -> Bool {
        value.isFinite && value >= minPulseSpeedHz && value <= maxPulseSpeedHz
    }

    public static func clampPulseSpeedHz(_ value: Double) -> Double {
        guard value.isFinite else { return defaultPulseSpeedHz }
        let clamped = min(max(value, minPulseSpeedHz), maxPulseSpeedHz)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidGlowIntensity(_ value: Double) -> Bool {
        value.isFinite && value >= minGlowIntensity && value <= maxGlowIntensity
    }

    public static func clampGlowIntensity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultGlowIntensity }
        let clamped = min(max(value, minGlowIntensity), maxGlowIntensity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct BrecciaHintPulsePreferencesSnapshot: Codable, Equatable, Sendable {
    public var waveform: BrecciaPulseWaveform
    public var pulseSpeedHz: Double
    public var glowIntensity: Double
    public var respectReduceMotionEnabled: Bool

    public static let `default` = BrecciaHintPulsePreferencesSnapshot(
        waveform: BrecciaHintPulseBounds.defaultWaveform,
        pulseSpeedHz: BrecciaHintPulseBounds.defaultPulseSpeedHz,
        glowIntensity: BrecciaHintPulseBounds.defaultGlowIntensity,
        respectReduceMotionEnabled: BrecciaHintPulseBounds.defaultRespectReduceMotionEnabled
    )

    public init(
        waveform: BrecciaPulseWaveform = BrecciaHintPulseBounds.defaultWaveform,
        pulseSpeedHz: Double = BrecciaHintPulseBounds.defaultPulseSpeedHz,
        glowIntensity: Double = BrecciaHintPulseBounds.defaultGlowIntensity,
        respectReduceMotionEnabled: Bool = BrecciaHintPulseBounds.defaultRespectReduceMotionEnabled
    ) {
        self.waveform = waveform
        self.pulseSpeedHz = BrecciaHintPulseBounds.clampPulseSpeedHz(pulseSpeedHz)
        self.glowIntensity = BrecciaHintPulseBounds.clampGlowIntensity(glowIntensity)
        self.respectReduceMotionEnabled = respectReduceMotionEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case waveform
        case pulseSpeedHz
        case glowIntensity
        case respectReduceMotionEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedWaveform = try container.decode(BrecciaPulseWaveform.self, forKey: .waveform)
        let decodedSpeed = try container.decode(Double.self, forKey: .pulseSpeedHz)
        let decodedGlow = try container.decode(Double.self, forKey: .glowIntensity)
        let decodedReduceMotion = try container.decode(Bool.self, forKey: .respectReduceMotionEnabled)

        guard BrecciaHintPulseBounds.isValidPulseSpeedHz(decodedSpeed) else {
            throw DecodingError.dataCorruptedError(
                forKey: .pulseSpeedHz,
                in: container,
                debugDescription: "pulseSpeedHz must be finite and within [0.5, 3.0]."
            )
        }
        guard BrecciaHintPulseBounds.isValidGlowIntensity(decodedGlow) else {
            throw DecodingError.dataCorruptedError(
                forKey: .glowIntensity,
                in: container,
                debugDescription: "glowIntensity must be finite and within [0.1, 1.0]."
            )
        }

        self.waveform = decodedWaveform
        self.pulseSpeedHz = decodedSpeed == 0.0 ? 0.0 : decodedSpeed
        self.glowIntensity = decodedGlow == 0.0 ? 0.0 : decodedGlow
        self.respectReduceMotionEnabled = decodedReduceMotion
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(waveform, forKey: .waveform)
        try container.encode(pulseSpeedHz == 0.0 ? 0.0 : pulseSpeedHz, forKey: .pulseSpeedHz)
        try container.encode(glowIntensity == 0.0 ? 0.0 : glowIntensity, forKey: .glowIntensity)
        try container.encode(respectReduceMotionEnabled, forKey: .respectReduceMotionEnabled)
    }

    public func effectivePulseSpeedHz(isReduceMotionActive: Bool) -> Double {
        if respectReduceMotionEnabled && isReduceMotionActive {
            return 0.0
        }
        let clamped = BrecciaHintPulseBounds.clampPulseSpeedHz(pulseSpeedHz)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func effectiveGlowIntensity(idleSeconds: Double) -> Double {
        let baseGlow = BrecciaHintPulseBounds.clampGlowIntensity(glowIntensity)
        let safeIdle: Double
        if idleSeconds == .infinity {
            safeIdle = BrecciaHintPulseBounds.maxIdleSeconds
        } else if idleSeconds == -.infinity {
            safeIdle = BrecciaHintPulseBounds.minIdleSeconds
        } else if idleSeconds.isFinite {
            safeIdle = min(max(idleSeconds, BrecciaHintPulseBounds.minIdleSeconds), BrecciaHintPulseBounds.maxIdleSeconds)
        } else {
            safeIdle = 0.0
        }
        let progress = safeIdle / BrecciaHintPulseBounds.maxIdleSeconds
        let raw = baseGlow * waveform.intensityMultiplier * (0.7 + progress * 0.3)
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(max(raw, BrecciaHintPulseBounds.minGlowIntensity), BrecciaHintPulseBounds.maxGlowIntensity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum BrecciaHintPulsePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved hint pulse preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save hint pulse preferences: \(reason)"
        }
    }
}

public protocol BrecciaHintPulsePreferencesStore: Sendable {
    func load() -> Result<BrecciaHintPulsePreferencesSnapshot, BrecciaHintPulsePreferencesError>
    func save(_ snapshot: BrecciaHintPulsePreferencesSnapshot) -> Result<Void, BrecciaHintPulsePreferencesError>
    func clear() -> Result<Void, BrecciaHintPulsePreferencesError>
}

public final class UserDefaultsBrecciaHintPulsePreferencesStore: BrecciaHintPulsePreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.brecciaHintPulsePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsBrecciaHintPulsePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<BrecciaHintPulsePreferencesSnapshot, BrecciaHintPulsePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(BrecciaHintPulsePreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: BrecciaHintPulsePreferencesSnapshot) -> Result<Void, BrecciaHintPulsePreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, BrecciaHintPulsePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryBrecciaHintPulsePreferencesStore: BrecciaHintPulsePreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: BrecciaHintPulsePreferencesSnapshot?
    private var forcedLoadError: BrecciaHintPulsePreferencesError?
    private var forcedSaveError: BrecciaHintPulsePreferencesError?

    public init(initialSnapshot: BrecciaHintPulsePreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: BrecciaHintPulsePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: BrecciaHintPulsePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<BrecciaHintPulsePreferencesSnapshot, BrecciaHintPulsePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: BrecciaHintPulsePreferencesSnapshot) -> Result<Void, BrecciaHintPulsePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, BrecciaHintPulsePreferencesError> {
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
public final class BrecciaHintPulsePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: BrecciaHintPulsePreferencesSnapshot
    @Published public private(set) var error: BrecciaHintPulsePreferencesError?

    private let store: BrecciaHintPulsePreferencesStore

    public init(store: BrecciaHintPulsePreferencesStore = UserDefaultsBrecciaHintPulsePreferencesStore()) {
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

    public func setWaveform(_ waveform: BrecciaPulseWaveform) {
        var next = snapshot
        next.waveform = waveform
        persist(next)
    }

    public func setPulseSpeedHz(_ speed: Double) {
        var next = snapshot
        next.pulseSpeedHz = BrecciaHintPulseBounds.clampPulseSpeedHz(speed)
        persist(next)
    }

    public func setGlowIntensity(_ intensity: Double) {
        var next = snapshot
        next.glowIntensity = BrecciaHintPulseBounds.clampGlowIntensity(intensity)
        persist(next)
    }

    public func setRespectReduceMotionEnabled(_ enabled: Bool) {
        var next = snapshot
        next.respectReduceMotionEnabled = enabled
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

    private func persist(_ next: BrecciaHintPulsePreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct BrecciaHintPulseErrorBannerView: View {
    public let error: BrecciaHintPulsePreferencesError
    public let onDismiss: () -> Void

    public init(error: BrecciaHintPulsePreferencesError, onDismiss: @escaping () -> Void) {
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

public struct BrecciaHintPulsePreferencesCardView: View {
    @ObservedObject public var controller: BrecciaHintPulsePreferencesController

    public init(controller: BrecciaHintPulsePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Hint Pulse")
                .font(.headline)

            if let error = controller.error {
                BrecciaHintPulseErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Waveform",
                selection: Binding(
                    get: { controller.snapshot.waveform },
                    set: { controller.setWaveform($0) }
                )
            ) {
                ForEach(BrecciaPulseWaveform.allCases) { waveform in
                    Text(waveform.displayName).tag(waveform)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Speed: %.1f Hz", controller.snapshot.pulseSpeedHz))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.pulseSpeedHz },
                        set: { controller.setPulseSpeedHz($0) }
                    ),
                    in: BrecciaHintPulseBounds.minPulseSpeedHz...BrecciaHintPulseBounds.maxPulseSpeedHz
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Glow: \(Int((controller.snapshot.glowIntensity * 100.0).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.glowIntensity },
                        set: { controller.setGlowIntensity($0) }
                    ),
                    in: BrecciaHintPulseBounds.minGlowIntensity...BrecciaHintPulseBounds.maxGlowIntensity
                )
            }

            Toggle(
                "Respect Reduce Motion",
                isOn: Binding(
                    get: { controller.snapshot.respectReduceMotionEnabled },
                    set: { controller.setRespectReduceMotionEnabled($0) }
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
