import Foundation

public enum ObsidianTintMode: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case onyx
    case amethyst
    case cobalt

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .onyx:
            return "Onyx"
        case .amethyst:
            return "Amethyst"
        case .cobalt:
            return "Cobalt"
        }
    }

    public var peakIntensity: Double {
        switch self {
        case .onyx:
            return 0.62
        case .amethyst:
            return 0.78
        case .cobalt:
            return 0.72
        }
    }
}

public enum ObsidianEdgeGlowBounds {
    public static let minGlowRadiusPoints: Double = 1.0
    public static let maxGlowRadiusPoints: Double = 24.0
    public static let defaultGlowRadiusPoints: Double = 8.0

    public static let minPulseRateHz: Double = 0.1
    public static let maxPulseRateHz: Double = 2.0
    public static let defaultPulseRateHz: Double = 0.6

    public static let defaultTintMode: ObsidianTintMode = .onyx
    public static let defaultReducedMotionOverrideEnabled: Bool = false

    public static let minDeviceScale: Double = 1.0
    public static let maxDeviceScale: Double = 4.0
    public static let maxComboLevel: Int = 10

    public static func isValidGlowRadiusPoints(_ value: Double) -> Bool {
        value.isFinite && value >= minGlowRadiusPoints && value <= maxGlowRadiusPoints
    }

    public static func clampGlowRadiusPoints(_ value: Double) -> Double {
        guard value.isFinite else { return defaultGlowRadiusPoints }
        let clamped = min(max(value, minGlowRadiusPoints), maxGlowRadiusPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidPulseRateHz(_ value: Double) -> Bool {
        value.isFinite && value >= minPulseRateHz && value <= maxPulseRateHz
    }

    public static func clampPulseRateHz(_ value: Double) -> Double {
        guard value.isFinite else { return defaultPulseRateHz }
        let clamped = min(max(value, minPulseRateHz), maxPulseRateHz)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct ObsidianEdgeGlowPreferencesSnapshot: Codable, Equatable, Sendable {
    public var tintMode: ObsidianTintMode
    public var glowRadiusPoints: Double
    public var pulseRateHz: Double
    public var reducedMotionOverrideEnabled: Bool

    public static let `default` = ObsidianEdgeGlowPreferencesSnapshot(
        tintMode: ObsidianEdgeGlowBounds.defaultTintMode,
        glowRadiusPoints: ObsidianEdgeGlowBounds.defaultGlowRadiusPoints,
        pulseRateHz: ObsidianEdgeGlowBounds.defaultPulseRateHz,
        reducedMotionOverrideEnabled: ObsidianEdgeGlowBounds.defaultReducedMotionOverrideEnabled
    )

    public init(
        tintMode: ObsidianTintMode = ObsidianEdgeGlowBounds.defaultTintMode,
        glowRadiusPoints: Double = ObsidianEdgeGlowBounds.defaultGlowRadiusPoints,
        pulseRateHz: Double = ObsidianEdgeGlowBounds.defaultPulseRateHz,
        reducedMotionOverrideEnabled: Bool = ObsidianEdgeGlowBounds.defaultReducedMotionOverrideEnabled
    ) {
        self.tintMode = tintMode
        self.glowRadiusPoints = ObsidianEdgeGlowBounds.clampGlowRadiusPoints(glowRadiusPoints)
        self.pulseRateHz = ObsidianEdgeGlowBounds.clampPulseRateHz(pulseRateHz)
        self.reducedMotionOverrideEnabled = reducedMotionOverrideEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case tintMode
        case glowRadiusPoints
        case pulseRateHz
        case reducedMotionOverrideEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedTint = try container.decode(ObsidianTintMode.self, forKey: .tintMode)
        let decodedRadius = try container.decode(Double.self, forKey: .glowRadiusPoints)
        let decodedPulse = try container.decode(Double.self, forKey: .pulseRateHz)
        let decodedReducedMotion = try container.decode(Bool.self, forKey: .reducedMotionOverrideEnabled)

        guard ObsidianEdgeGlowBounds.isValidGlowRadiusPoints(decodedRadius) else {
            throw DecodingError.dataCorruptedError(
                forKey: .glowRadiusPoints,
                in: container,
                debugDescription: "glowRadiusPoints must be finite and within [1.0, 24.0]."
            )
        }
        guard ObsidianEdgeGlowBounds.isValidPulseRateHz(decodedPulse) else {
            throw DecodingError.dataCorruptedError(
                forKey: .pulseRateHz,
                in: container,
                debugDescription: "pulseRateHz must be finite and within [0.1, 2.0]."
            )
        }

        self.tintMode = decodedTint
        self.glowRadiusPoints = decodedRadius == 0.0 ? 0.0 : decodedRadius
        self.pulseRateHz = decodedPulse == 0.0 ? 0.0 : decodedPulse
        self.reducedMotionOverrideEnabled = decodedReducedMotion
    }

    public func validated() -> ObsidianEdgeGlowPreferencesSnapshot {
        ObsidianEdgeGlowPreferencesSnapshot(
            tintMode: tintMode,
            glowRadiusPoints: glowRadiusPoints,
            pulseRateHz: pulseRateHz,
            reducedMotionOverrideEnabled: reducedMotionOverrideEnabled
        )
    }

    public func instantaneousOpacity(elapsedSeconds: Double, comboLevel: Int) -> Double {
        let boundedCombo = min(max(comboLevel, 0), ObsidianEdgeGlowBounds.maxComboLevel)
        let comboBoost = 1.0 + Double(boundedCombo) * 0.03
        if reducedMotionOverrideEnabled {
            let steady = tintMode.peakIntensity * comboBoost * 0.85
            guard steady.isFinite else { return 0.0 }
            let clamped = min(max(steady, 0.0), 1.0)
            return clamped == 0.0 ? 0.0 : clamped
        }
        guard elapsedSeconds.isFinite, elapsedSeconds >= 0.0, pulseRateHz.isFinite else {
            return 0.0
        }
        let phase = 2.0 * Double.pi * pulseRateHz * elapsedSeconds
        guard phase.isFinite else { return 0.0 }
        let wave = 0.55 + 0.45 * sin(phase)
        let result = tintMode.peakIntensity * comboBoost * wave
        guard result.isFinite else { return 0.0 }
        let clamped = min(max(result, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func effectiveBlurRadius(deviceScale: Double) -> Double {
        let boundedScale: Double
        if deviceScale == .infinity {
            boundedScale = ObsidianEdgeGlowBounds.maxDeviceScale
        } else if deviceScale.isFinite, deviceScale > 0.0 {
            boundedScale = min(
                max(deviceScale, ObsidianEdgeGlowBounds.minDeviceScale),
                ObsidianEdgeGlowBounds.maxDeviceScale
            )
        } else {
            return 0.0
        }
        let result = glowRadiusPoints * (0.75 + 0.25 * (boundedScale / ObsidianEdgeGlowBounds.maxDeviceScale))
        guard result.isFinite, result >= 0.0 else { return 0.0 }
        return result == 0.0 ? 0.0 : result
    }
}

public enum ObsidianEdgeGlowPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol ObsidianEdgeGlowPreferencesStore: Sendable {
    func load() -> Result<ObsidianEdgeGlowPreferencesSnapshot, ObsidianEdgeGlowPreferencesError>
    func save(_ snapshot: ObsidianEdgeGlowPreferencesSnapshot) -> Result<Void, ObsidianEdgeGlowPreferencesError>
    func clear() -> Result<Void, ObsidianEdgeGlowPreferencesError>
}

public final class InMemoryObsidianEdgeGlowPreferencesStore: ObsidianEdgeGlowPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: ObsidianEdgeGlowPreferencesSnapshot
    private var forcedSaveError: ObsidianEdgeGlowPreferencesError?
    private var forcedLoadError: ObsidianEdgeGlowPreferencesError?

    public init(initial: ObsidianEdgeGlowPreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: ObsidianEdgeGlowPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: ObsidianEdgeGlowPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<ObsidianEdgeGlowPreferencesSnapshot, ObsidianEdgeGlowPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: ObsidianEdgeGlowPreferencesSnapshot) -> Result<Void, ObsidianEdgeGlowPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, ObsidianEdgeGlowPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsObsidianEdgeGlowPreferencesStore: ObsidianEdgeGlowPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.obsidianEdgeGlowPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsObsidianEdgeGlowPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<ObsidianEdgeGlowPreferencesSnapshot, ObsidianEdgeGlowPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(ObsidianEdgeGlowPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: ObsidianEdgeGlowPreferencesSnapshot) -> Result<Void, ObsidianEdgeGlowPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, ObsidianEdgeGlowPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class ObsidianEdgeGlowPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: ObsidianEdgeGlowPreferencesSnapshot
    @Published public private(set) var error: ObsidianEdgeGlowPreferencesError?

    private let store: any ObsidianEdgeGlowPreferencesStore

    public init(store: any ObsidianEdgeGlowPreferencesStore = UserDefaultsObsidianEdgeGlowPreferencesStore()) {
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

    public func setTintMode(_ tint: ObsidianTintMode) {
        var next = snapshot
        next.tintMode = tint
        apply(next)
    }

    public func setGlowRadiusPoints(_ radius: Double) {
        var next = snapshot
        next.glowRadiusPoints = ObsidianEdgeGlowBounds.clampGlowRadiusPoints(radius)
        apply(next)
    }

    public func setPulseRateHz(_ rate: Double) {
        var next = snapshot
        next.pulseRateHz = ObsidianEdgeGlowBounds.clampPulseRateHz(rate)
        apply(next)
    }

    public func setReducedMotionOverrideEnabled(_ enabled: Bool) {
        var next = snapshot
        next.reducedMotionOverrideEnabled = enabled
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

    private func apply(_ candidate: ObsidianEdgeGlowPreferencesSnapshot) {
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

public struct ObsidianEdgeGlowErrorBannerView: View {
    public let error: ObsidianEdgeGlowPreferencesError
    public let onDismiss: () -> Void

    public init(error: ObsidianEdgeGlowPreferencesError, onDismiss: @escaping () -> Void) {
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
            return "Saved obsidian edge glow settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save obsidian edge glow settings: \(reason)"
        }
    }
}

public struct ObsidianEdgeGlowCardView: View {
    @ObservedObject public var controller: ObsidianEdgeGlowPreferencesController

    public init(controller: ObsidianEdgeGlowPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Obsidian Edge Glow")
                .font(.headline)

            if let error = controller.error {
                ObsidianEdgeGlowErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Tint Mode",
                selection: Binding(
                    get: { controller.snapshot.tintMode },
                    set: { controller.setTintMode($0) }
                )
            ) {
                ForEach(ObsidianTintMode.allCases) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Glow Radius: \(Int(controller.snapshot.glowRadiusPoints.rounded())) pt")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.glowRadiusPoints },
                        set: { controller.setGlowRadiusPoints($0) }
                    ),
                    in: ObsidianEdgeGlowBounds.minGlowRadiusPoints...ObsidianEdgeGlowBounds.maxGlowRadiusPoints
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Pulse Rate: \(String(format: "%.1f Hz", controller.snapshot.pulseRateHz))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.pulseRateHz },
                        set: { controller.setPulseRateHz($0) }
                    ),
                    in: ObsidianEdgeGlowBounds.minPulseRateHz...ObsidianEdgeGlowBounds.maxPulseRateHz
                )
            }

            Toggle(
                "Static Glow (Reduce Motion)",
                isOn: Binding(
                    get: { controller.snapshot.reducedMotionOverrideEnabled },
                    set: { controller.setReducedMotionOverrideEnabled($0) }
                )
            )

            Button("Reset Glow Defaults") {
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
