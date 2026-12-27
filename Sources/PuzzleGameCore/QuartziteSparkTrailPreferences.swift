import Foundation

public enum QuartziteTrailDensity: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case sparse
    case balanced
    case luminous

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .sparse:
            return "Sparse"
        case .balanced:
            return "Balanced"
        case .luminous:
            return "Luminous"
        }
    }

    public var baseParticleCount: Int {
        switch self {
        case .sparse:
            return 6
        case .balanced:
            return 12
        case .luminous:
            return 20
        }
    }
}

public enum QuartziteSparkTrailBounds {
    public static let minTrailOpacity: Double = 0.0
    public static let maxTrailOpacity: Double = 1.0
    public static let defaultTrailOpacity: Double = 0.55

    public static let minFadeDurationSeconds: Double = 0.15
    public static let maxFadeDurationSeconds: Double = 2.0
    public static let defaultFadeDurationSeconds: Double = 0.65

    public static let defaultTrailDensity: QuartziteTrailDensity = .balanced
    public static let defaultReducedMotionRespectEnabled: Bool = true

    public static let maxVelocity: Double = 3.0
    public static let maxStreakLevel: Int = 10

    public static func isValidTrailOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minTrailOpacity && value <= maxTrailOpacity
    }

    public static func clampTrailOpacity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultTrailOpacity }
        let clamped = min(max(value, minTrailOpacity), maxTrailOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidFadeDurationSeconds(_ value: Double) -> Bool {
        value.isFinite && value >= minFadeDurationSeconds && value <= maxFadeDurationSeconds
    }

    public static func clampFadeDurationSeconds(_ value: Double) -> Double {
        guard value.isFinite else { return defaultFadeDurationSeconds }
        let clamped = min(max(value, minFadeDurationSeconds), maxFadeDurationSeconds)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct QuartziteSparkTrailPreferencesSnapshot: Codable, Equatable, Sendable {
    public var trailDensity: QuartziteTrailDensity
    public var trailOpacity: Double
    public var fadeDurationSeconds: Double
    public var reducedMotionRespectEnabled: Bool

    public static let `default` = QuartziteSparkTrailPreferencesSnapshot(
        trailDensity: QuartziteSparkTrailBounds.defaultTrailDensity,
        trailOpacity: QuartziteSparkTrailBounds.defaultTrailOpacity,
        fadeDurationSeconds: QuartziteSparkTrailBounds.defaultFadeDurationSeconds,
        reducedMotionRespectEnabled: QuartziteSparkTrailBounds.defaultReducedMotionRespectEnabled
    )

    public init(
        trailDensity: QuartziteTrailDensity = QuartziteSparkTrailBounds.defaultTrailDensity,
        trailOpacity: Double = QuartziteSparkTrailBounds.defaultTrailOpacity,
        fadeDurationSeconds: Double = QuartziteSparkTrailBounds.defaultFadeDurationSeconds,
        reducedMotionRespectEnabled: Bool = QuartziteSparkTrailBounds.defaultReducedMotionRespectEnabled
    ) {
        self.trailDensity = trailDensity
        self.trailOpacity = QuartziteSparkTrailBounds.clampTrailOpacity(trailOpacity)
        self.fadeDurationSeconds = QuartziteSparkTrailBounds.clampFadeDurationSeconds(fadeDurationSeconds)
        self.reducedMotionRespectEnabled = reducedMotionRespectEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case trailDensity
        case trailOpacity
        case fadeDurationSeconds
        case reducedMotionRespectEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedDensity = try container.decode(QuartziteTrailDensity.self, forKey: .trailDensity)
        let decodedOpacity = try container.decode(Double.self, forKey: .trailOpacity)
        let decodedFade = try container.decode(Double.self, forKey: .fadeDurationSeconds)
        let decodedReducedMotion = try container.decode(Bool.self, forKey: .reducedMotionRespectEnabled)

        guard QuartziteSparkTrailBounds.isValidTrailOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .trailOpacity,
                in: container,
                debugDescription: "trailOpacity must be finite and within [0.0, 1.0]."
            )
        }
        guard QuartziteSparkTrailBounds.isValidFadeDurationSeconds(decodedFade) else {
            throw DecodingError.dataCorruptedError(
                forKey: .fadeDurationSeconds,
                in: container,
                debugDescription: "fadeDurationSeconds must be finite and within [0.15, 2.0]."
            )
        }

        self.trailDensity = decodedDensity
        self.trailOpacity = decodedOpacity == 0.0 ? 0.0 : decodedOpacity
        self.fadeDurationSeconds = decodedFade == 0.0 ? 0.0 : decodedFade
        self.reducedMotionRespectEnabled = decodedReducedMotion
    }

    public func validated() -> QuartziteSparkTrailPreferencesSnapshot {
        QuartziteSparkTrailPreferencesSnapshot(
            trailDensity: trailDensity,
            trailOpacity: trailOpacity,
            fadeDurationSeconds: fadeDurationSeconds,
            reducedMotionRespectEnabled: reducedMotionRespectEnabled
        )
    }

    public func effectiveParticleCount(velocity: Double, isReduceMotionActive: Bool) -> Int {
        if reducedMotionRespectEnabled && isReduceMotionActive {
            return 0
        }
        let safeVelocity: Double
        if velocity.isInfinite {
            safeVelocity = QuartziteSparkTrailBounds.maxVelocity
        } else if velocity.isFinite {
            safeVelocity = min(max(abs(velocity), 0.0), QuartziteSparkTrailBounds.maxVelocity)
        } else {
            safeVelocity = 0.0
        }
        let multiplier = 0.5 + safeVelocity * 0.5
        let raw = Double(trailDensity.baseParticleCount) * multiplier
        guard raw.isFinite, raw >= 0.0 else { return 0 }
        return Int(raw.rounded())
    }

    public func effectiveTrailOpacity(streakLevel: Int, isReduceMotionActive: Bool) -> Double {
        if reducedMotionRespectEnabled && isReduceMotionActive {
            return 0.0
        }
        guard trailOpacity.isFinite, trailOpacity > 0.0 else { return 0.0 }
        let boundedStreak = min(max(streakLevel, 0), QuartziteSparkTrailBounds.maxStreakLevel)
        let multiplier = 1.0 + Double(boundedStreak) * 0.05
        let raw = trailOpacity * multiplier
        guard raw.isFinite else { return 0.0 }
        let clamped = min(max(raw, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum QuartziteSparkTrailPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol QuartziteSparkTrailPreferencesStore: Sendable {
    func load() -> Result<QuartziteSparkTrailPreferencesSnapshot, QuartziteSparkTrailPreferencesError>
    func save(_ snapshot: QuartziteSparkTrailPreferencesSnapshot) -> Result<Void, QuartziteSparkTrailPreferencesError>
    func clear() -> Result<Void, QuartziteSparkTrailPreferencesError>
}

public final class InMemoryQuartziteSparkTrailPreferencesStore: QuartziteSparkTrailPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: QuartziteSparkTrailPreferencesSnapshot
    private var forcedSaveError: QuartziteSparkTrailPreferencesError?
    private var forcedLoadError: QuartziteSparkTrailPreferencesError?

    public init(initial: QuartziteSparkTrailPreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: QuartziteSparkTrailPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: QuartziteSparkTrailPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<QuartziteSparkTrailPreferencesSnapshot, QuartziteSparkTrailPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: QuartziteSparkTrailPreferencesSnapshot) -> Result<Void, QuartziteSparkTrailPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, QuartziteSparkTrailPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsQuartziteSparkTrailPreferencesStore: QuartziteSparkTrailPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.quartziteSparkTrailPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsQuartziteSparkTrailPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<QuartziteSparkTrailPreferencesSnapshot, QuartziteSparkTrailPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(QuartziteSparkTrailPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: QuartziteSparkTrailPreferencesSnapshot) -> Result<Void, QuartziteSparkTrailPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, QuartziteSparkTrailPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class QuartziteSparkTrailPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: QuartziteSparkTrailPreferencesSnapshot
    @Published public private(set) var error: QuartziteSparkTrailPreferencesError?

    private let store: any QuartziteSparkTrailPreferencesStore

    public init(store: any QuartziteSparkTrailPreferencesStore = UserDefaultsQuartziteSparkTrailPreferencesStore()) {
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

    public func setTrailDensity(_ density: QuartziteTrailDensity) {
        var next = snapshot
        next.trailDensity = density
        apply(next)
    }

    public func setTrailOpacity(_ opacity: Double) {
        var next = snapshot
        next.trailOpacity = QuartziteSparkTrailBounds.clampTrailOpacity(opacity)
        apply(next)
    }

    public func setFadeDurationSeconds(_ seconds: Double) {
        var next = snapshot
        next.fadeDurationSeconds = QuartziteSparkTrailBounds.clampFadeDurationSeconds(seconds)
        apply(next)
    }

    public func setReducedMotionRespectEnabled(_ enabled: Bool) {
        var next = snapshot
        next.reducedMotionRespectEnabled = enabled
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

    private func apply(_ candidate: QuartziteSparkTrailPreferencesSnapshot) {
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

public struct QuartziteSparkTrailErrorBannerView: View {
    public let error: QuartziteSparkTrailPreferencesError
    public let onDismiss: () -> Void

    public init(error: QuartziteSparkTrailPreferencesError, onDismiss: @escaping () -> Void) {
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
            return "Saved quartzite spark trail settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save quartzite spark trail settings: \(reason)"
        }
    }
}

public struct QuartziteSparkTrailCardView: View {
    @ObservedObject public var controller: QuartziteSparkTrailPreferencesController

    public init(controller: QuartziteSparkTrailPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quartzite Spark Trail")
                .font(.headline)

            if let error = controller.error {
                QuartziteSparkTrailErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Trail Density",
                selection: Binding(
                    get: { controller.snapshot.trailDensity },
                    set: { controller.setTrailDensity($0) }
                )
            ) {
                ForEach(QuartziteTrailDensity.allCases) { density in
                    Text(density.displayName).tag(density)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Opacity: \(Int((controller.snapshot.trailOpacity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.trailOpacity },
                        set: { controller.setTrailOpacity($0) }
                    ),
                    in: QuartziteSparkTrailBounds.minTrailOpacity...QuartziteSparkTrailBounds.maxTrailOpacity
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Fade Duration: \(String(format: "%.2fs", controller.snapshot.fadeDurationSeconds))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.fadeDurationSeconds },
                        set: { controller.setFadeDurationSeconds($0) }
                    ),
                    in: QuartziteSparkTrailBounds.minFadeDurationSeconds...QuartziteSparkTrailBounds.maxFadeDurationSeconds
                )
            }

            Toggle(
                "Respect Reduce Motion",
                isOn: Binding(
                    get: { controller.snapshot.reducedMotionRespectEnabled },
                    set: { controller.setReducedMotionRespectEnabled($0) }
                )
            )

            Button("Reset Trail Defaults") {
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
