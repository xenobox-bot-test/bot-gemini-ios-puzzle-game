import Foundation

public enum KimberliteBurstPattern: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case fountain
    case radial
    case rain

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .fountain:
            return "Fountain"
        case .radial:
            return "Radial"
        case .rain:
            return "Rain"
        }
    }

    public var densityMultiplier: Double {
        switch self {
        case .fountain:
            return 1.0
        case .radial:
            return 1.2
        case .rain:
            return 0.85
        }
    }
}

public enum KimberliteVictoryConfettiBounds {
    public static let minParticleCount: Double = 20.0
    public static let maxParticleCount: Double = 200.0
    public static let defaultParticleCount: Double = 80.0
    public static let maxEffectiveParticleCount: Double = 240.0

    public static let minDurationSeconds: Double = 0.5
    public static let maxDurationSeconds: Double = 5.0
    public static let defaultDurationSeconds: Double = 2.2

    public static let minStreakCount: Double = 0.0
    public static let maxStreakCount: Double = 10.0

    public static let defaultBurstPattern: KimberliteBurstPattern = .fountain
    public static let defaultRespectReduceMotionEnabled: Bool = true

    public static func isValidParticleCount(_ value: Double) -> Bool {
        value.isFinite && value >= minParticleCount && value <= maxParticleCount
    }

    public static func clampParticleCount(_ value: Double) -> Double {
        guard value.isFinite else { return defaultParticleCount }
        let clamped = min(max(value, minParticleCount), maxParticleCount)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidDurationSeconds(_ value: Double) -> Bool {
        value.isFinite && value >= minDurationSeconds && value <= maxDurationSeconds
    }

    public static func clampDurationSeconds(_ value: Double) -> Double {
        guard value.isFinite else { return defaultDurationSeconds }
        let clamped = min(max(value, minDurationSeconds), maxDurationSeconds)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct KimberliteVictoryConfettiPreferencesSnapshot: Codable, Equatable, Sendable {
    public var burstPattern: KimberliteBurstPattern
    public var particleCount: Double
    public var durationSeconds: Double
    public var respectReduceMotionEnabled: Bool

    public static let `default` = KimberliteVictoryConfettiPreferencesSnapshot(
        burstPattern: KimberliteVictoryConfettiBounds.defaultBurstPattern,
        particleCount: KimberliteVictoryConfettiBounds.defaultParticleCount,
        durationSeconds: KimberliteVictoryConfettiBounds.defaultDurationSeconds,
        respectReduceMotionEnabled: KimberliteVictoryConfettiBounds.defaultRespectReduceMotionEnabled
    )

    public init(
        burstPattern: KimberliteBurstPattern = KimberliteVictoryConfettiBounds.defaultBurstPattern,
        particleCount: Double = KimberliteVictoryConfettiBounds.defaultParticleCount,
        durationSeconds: Double = KimberliteVictoryConfettiBounds.defaultDurationSeconds,
        respectReduceMotionEnabled: Bool = KimberliteVictoryConfettiBounds.defaultRespectReduceMotionEnabled
    ) {
        self.burstPattern = burstPattern
        self.particleCount = KimberliteVictoryConfettiBounds.clampParticleCount(particleCount)
        self.durationSeconds = KimberliteVictoryConfettiBounds.clampDurationSeconds(durationSeconds)
        self.respectReduceMotionEnabled = respectReduceMotionEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case burstPattern
        case particleCount
        case durationSeconds
        case respectReduceMotionEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedPattern = try container.decode(KimberliteBurstPattern.self, forKey: .burstPattern)
        let decodedCount = try container.decode(Double.self, forKey: .particleCount)
        let decodedDuration = try container.decode(Double.self, forKey: .durationSeconds)
        let decodedReduceMotion = try container.decode(Bool.self, forKey: .respectReduceMotionEnabled)

        guard KimberliteVictoryConfettiBounds.isValidParticleCount(decodedCount) else {
            throw DecodingError.dataCorruptedError(
                forKey: .particleCount,
                in: container,
                debugDescription: "particleCount must be finite and within [20.0, 200.0]."
            )
        }
        guard KimberliteVictoryConfettiBounds.isValidDurationSeconds(decodedDuration) else {
            throw DecodingError.dataCorruptedError(
                forKey: .durationSeconds,
                in: container,
                debugDescription: "durationSeconds must be finite and within [0.5, 5.0]."
            )
        }

        self.burstPattern = decodedPattern
        self.particleCount = decodedCount == 0.0 ? 0.0 : decodedCount
        self.durationSeconds = decodedDuration == 0.0 ? 0.0 : decodedDuration
        self.respectReduceMotionEnabled = decodedReduceMotion
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(burstPattern, forKey: .burstPattern)
        try container.encode(particleCount == 0.0 ? 0.0 : particleCount, forKey: .particleCount)
        try container.encode(durationSeconds == 0.0 ? 0.0 : durationSeconds, forKey: .durationSeconds)
        try container.encode(respectReduceMotionEnabled, forKey: .respectReduceMotionEnabled)
    }

    public func effectiveParticleCount(isReduceMotionActive: Bool) -> Double {
        if respectReduceMotionEnabled && isReduceMotionActive {
            return 0.0
        }
        let baseCount = KimberliteVictoryConfettiBounds.clampParticleCount(particleCount)
        let raw = baseCount * burstPattern.densityMultiplier
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(raw, KimberliteVictoryConfettiBounds.maxEffectiveParticleCount)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func effectiveDurationSeconds(streakCount: Double) -> Double {
        let baseDuration = KimberliteVictoryConfettiBounds.clampDurationSeconds(durationSeconds)
        let safeStreak: Double
        if streakCount == .infinity {
            safeStreak = KimberliteVictoryConfettiBounds.maxStreakCount
        } else if streakCount == -.infinity {
            safeStreak = KimberliteVictoryConfettiBounds.minStreakCount
        } else if streakCount.isFinite {
            safeStreak = min(max(streakCount, KimberliteVictoryConfettiBounds.minStreakCount), KimberliteVictoryConfettiBounds.maxStreakCount)
        } else {
            safeStreak = 0.0
        }
        let bonusMultiplier = 1.0 + (safeStreak / KimberliteVictoryConfettiBounds.maxStreakCount) * 0.5
        let raw = baseDuration * bonusMultiplier
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        return raw == 0.0 ? 0.0 : raw
    }
}

public enum KimberliteVictoryConfettiPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved victory confetti preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save victory confetti preferences: \(reason)"
        }
    }
}

public protocol KimberliteVictoryConfettiPreferencesStore: Sendable {
    func load() -> Result<KimberliteVictoryConfettiPreferencesSnapshot, KimberliteVictoryConfettiPreferencesError>
    func save(_ snapshot: KimberliteVictoryConfettiPreferencesSnapshot) -> Result<Void, KimberliteVictoryConfettiPreferencesError>
    func clear() -> Result<Void, KimberliteVictoryConfettiPreferencesError>
}

public final class UserDefaultsKimberliteVictoryConfettiPreferencesStore: KimberliteVictoryConfettiPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.kimberliteVictoryConfettiPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsKimberliteVictoryConfettiPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<KimberliteVictoryConfettiPreferencesSnapshot, KimberliteVictoryConfettiPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(KimberliteVictoryConfettiPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: KimberliteVictoryConfettiPreferencesSnapshot) -> Result<Void, KimberliteVictoryConfettiPreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, KimberliteVictoryConfettiPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryKimberliteVictoryConfettiPreferencesStore: KimberliteVictoryConfettiPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: KimberliteVictoryConfettiPreferencesSnapshot?
    private var forcedLoadError: KimberliteVictoryConfettiPreferencesError?
    private var forcedSaveError: KimberliteVictoryConfettiPreferencesError?

    public init(initialSnapshot: KimberliteVictoryConfettiPreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: KimberliteVictoryConfettiPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: KimberliteVictoryConfettiPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<KimberliteVictoryConfettiPreferencesSnapshot, KimberliteVictoryConfettiPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: KimberliteVictoryConfettiPreferencesSnapshot) -> Result<Void, KimberliteVictoryConfettiPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, KimberliteVictoryConfettiPreferencesError> {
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
public final class KimberliteVictoryConfettiPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: KimberliteVictoryConfettiPreferencesSnapshot
    @Published public private(set) var error: KimberliteVictoryConfettiPreferencesError?

    private let store: KimberliteVictoryConfettiPreferencesStore

    public init(store: KimberliteVictoryConfettiPreferencesStore = UserDefaultsKimberliteVictoryConfettiPreferencesStore()) {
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

    public func setBurstPattern(_ pattern: KimberliteBurstPattern) {
        var next = snapshot
        next.burstPattern = pattern
        persist(next)
    }

    public func setParticleCount(_ count: Double) {
        var next = snapshot
        next.particleCount = KimberliteVictoryConfettiBounds.clampParticleCount(count)
        persist(next)
    }

    public func setDurationSeconds(_ seconds: Double) {
        var next = snapshot
        next.durationSeconds = KimberliteVictoryConfettiBounds.clampDurationSeconds(seconds)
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

    private func persist(_ next: KimberliteVictoryConfettiPreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct KimberliteVictoryConfettiErrorBannerView: View {
    public let error: KimberliteVictoryConfettiPreferencesError
    public let onDismiss: () -> Void

    public init(error: KimberliteVictoryConfettiPreferencesError, onDismiss: @escaping () -> Void) {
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

public struct KimberliteVictoryConfettiPreferencesCardView: View {
    @ObservedObject public var controller: KimberliteVictoryConfettiPreferencesController

    public init(controller: KimberliteVictoryConfettiPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Victory Confetti")
                .font(.headline)

            if let error = controller.error {
                KimberliteVictoryConfettiErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Pattern",
                selection: Binding(
                    get: { controller.snapshot.burstPattern },
                    set: { controller.setBurstPattern($0) }
                )
            ) {
                ForEach(KimberliteBurstPattern.allCases) { pattern in
                    Text(pattern.displayName).tag(pattern)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Particles: \(Int(controller.snapshot.particleCount.rounded()))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.particleCount },
                        set: { controller.setParticleCount($0) }
                    ),
                    in: KimberliteVictoryConfettiBounds.minParticleCount...KimberliteVictoryConfettiBounds.maxParticleCount
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Duration: %.1fs", controller.snapshot.durationSeconds))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.durationSeconds },
                        set: { controller.setDurationSeconds($0) }
                    ),
                    in: KimberliteVictoryConfettiBounds.minDurationSeconds...KimberliteVictoryConfettiBounds.maxDurationSeconds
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
