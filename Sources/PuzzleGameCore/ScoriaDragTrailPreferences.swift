import Foundation

public enum ScoriaTrailStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case ribbon
    case spark
    case ember

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .ribbon:
            return "Ribbon"
        case .spark:
            return "Spark"
        case .ember:
            return "Ember"
        }
    }

    public var lengthMultiplier: Double {
        switch self {
        case .ribbon:
            return 1.0
        case .spark:
            return 0.8
        case .ember:
            return 1.2
        }
    }
}

public enum ScoriaDragTrailBounds {
    public static let minTrailLengthPoints: Double = 20.0
    public static let maxTrailLengthPoints: Double = 240.0
    public static let defaultTrailLengthPoints: Double = 100.0
    public static let maxEffectiveTrailLengthPoints: Double = 360.0

    public static let minFadeOpacity: Double = 0.1
    public static let maxFadeOpacity: Double = 1.0
    public static let defaultFadeOpacity: Double = 0.7

    public static let minVelocityPointsPerSecond: Double = 0.0
    public static let maxVelocityPointsPerSecond: Double = 1000.0

    public static let defaultTrailStyle: ScoriaTrailStyle = .ribbon
    public static let defaultRespectReduceMotionEnabled: Bool = true

    public static func isValidTrailLengthPoints(_ value: Double) -> Bool {
        value.isFinite && value >= minTrailLengthPoints && value <= maxTrailLengthPoints
    }

    public static func clampTrailLengthPoints(_ value: Double) -> Double {
        guard value.isFinite else { return defaultTrailLengthPoints }
        let clamped = min(max(value, minTrailLengthPoints), maxTrailLengthPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidFadeOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minFadeOpacity && value <= maxFadeOpacity
    }

    public static func clampFadeOpacity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultFadeOpacity }
        let clamped = min(max(value, minFadeOpacity), maxFadeOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct ScoriaDragTrailPreferencesSnapshot: Codable, Equatable, Sendable {
    public var trailStyle: ScoriaTrailStyle
    public var trailLengthPoints: Double
    public var fadeOpacity: Double
    public var respectReduceMotionEnabled: Bool

    public static let `default` = ScoriaDragTrailPreferencesSnapshot(
        trailStyle: ScoriaDragTrailBounds.defaultTrailStyle,
        trailLengthPoints: ScoriaDragTrailBounds.defaultTrailLengthPoints,
        fadeOpacity: ScoriaDragTrailBounds.defaultFadeOpacity,
        respectReduceMotionEnabled: ScoriaDragTrailBounds.defaultRespectReduceMotionEnabled
    )

    public init(
        trailStyle: ScoriaTrailStyle = ScoriaDragTrailBounds.defaultTrailStyle,
        trailLengthPoints: Double = ScoriaDragTrailBounds.defaultTrailLengthPoints,
        fadeOpacity: Double = ScoriaDragTrailBounds.defaultFadeOpacity,
        respectReduceMotionEnabled: Bool = ScoriaDragTrailBounds.defaultRespectReduceMotionEnabled
    ) {
        self.trailStyle = trailStyle
        self.trailLengthPoints = ScoriaDragTrailBounds.clampTrailLengthPoints(trailLengthPoints)
        self.fadeOpacity = ScoriaDragTrailBounds.clampFadeOpacity(fadeOpacity)
        self.respectReduceMotionEnabled = respectReduceMotionEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case trailStyle
        case trailLengthPoints
        case fadeOpacity
        case respectReduceMotionEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedStyle = try container.decode(ScoriaTrailStyle.self, forKey: .trailStyle)
        let decodedLength = try container.decode(Double.self, forKey: .trailLengthPoints)
        let decodedOpacity = try container.decode(Double.self, forKey: .fadeOpacity)
        let decodedReduceMotion = try container.decode(Bool.self, forKey: .respectReduceMotionEnabled)

        guard ScoriaDragTrailBounds.isValidTrailLengthPoints(decodedLength) else {
            throw DecodingError.dataCorruptedError(
                forKey: .trailLengthPoints,
                in: container,
                debugDescription: "trailLengthPoints must be finite and within [20.0, 240.0]."
            )
        }
        guard ScoriaDragTrailBounds.isValidFadeOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .fadeOpacity,
                in: container,
                debugDescription: "fadeOpacity must be finite and within [0.1, 1.0]."
            )
        }

        self.trailStyle = decodedStyle
        self.trailLengthPoints = decodedLength == 0.0 ? 0.0 : decodedLength
        self.fadeOpacity = decodedOpacity == 0.0 ? 0.0 : decodedOpacity
        self.respectReduceMotionEnabled = decodedReduceMotion
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(trailStyle, forKey: .trailStyle)
        try container.encode(trailLengthPoints == 0.0 ? 0.0 : trailLengthPoints, forKey: .trailLengthPoints)
        try container.encode(fadeOpacity == 0.0 ? 0.0 : fadeOpacity, forKey: .fadeOpacity)
        try container.encode(respectReduceMotionEnabled, forKey: .respectReduceMotionEnabled)
    }

    public func effectiveFadeOpacity(isReduceMotionActive: Bool) -> Double {
        if respectReduceMotionEnabled && isReduceMotionActive {
            return 0.0
        }
        let clamped = ScoriaDragTrailBounds.clampFadeOpacity(fadeOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func effectiveTrailLengthPoints(velocityPointsPerSecond: Double) -> Double {
        let baseLength = ScoriaDragTrailBounds.clampTrailLengthPoints(trailLengthPoints)
        let safeVelocity: Double
        if velocityPointsPerSecond == .infinity {
            safeVelocity = ScoriaDragTrailBounds.maxVelocityPointsPerSecond
        } else if velocityPointsPerSecond == -.infinity {
            safeVelocity = ScoriaDragTrailBounds.minVelocityPointsPerSecond
        } else if velocityPointsPerSecond.isFinite {
            safeVelocity = min(max(velocityPointsPerSecond, ScoriaDragTrailBounds.minVelocityPointsPerSecond), ScoriaDragTrailBounds.maxVelocityPointsPerSecond)
        } else {
            safeVelocity = 0.0
        }
        let velocityFactor = 0.5 + (safeVelocity / ScoriaDragTrailBounds.maxVelocityPointsPerSecond) * 0.5
        let raw = baseLength * trailStyle.lengthMultiplier * velocityFactor
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(raw, ScoriaDragTrailBounds.maxEffectiveTrailLengthPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum ScoriaDragTrailPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved drag trail preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save drag trail preferences: \(reason)"
        }
    }
}

public protocol ScoriaDragTrailPreferencesStore: Sendable {
    func load() -> Result<ScoriaDragTrailPreferencesSnapshot, ScoriaDragTrailPreferencesError>
    func save(_ snapshot: ScoriaDragTrailPreferencesSnapshot) -> Result<Void, ScoriaDragTrailPreferencesError>
    func clear() -> Result<Void, ScoriaDragTrailPreferencesError>
}

public final class UserDefaultsScoriaDragTrailPreferencesStore: ScoriaDragTrailPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.scoriaDragTrailPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsScoriaDragTrailPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<ScoriaDragTrailPreferencesSnapshot, ScoriaDragTrailPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(ScoriaDragTrailPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: ScoriaDragTrailPreferencesSnapshot) -> Result<Void, ScoriaDragTrailPreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, ScoriaDragTrailPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryScoriaDragTrailPreferencesStore: ScoriaDragTrailPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: ScoriaDragTrailPreferencesSnapshot?
    private var forcedLoadError: ScoriaDragTrailPreferencesError?
    private var forcedSaveError: ScoriaDragTrailPreferencesError?

    public init(initialSnapshot: ScoriaDragTrailPreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: ScoriaDragTrailPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: ScoriaDragTrailPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<ScoriaDragTrailPreferencesSnapshot, ScoriaDragTrailPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: ScoriaDragTrailPreferencesSnapshot) -> Result<Void, ScoriaDragTrailPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, ScoriaDragTrailPreferencesError> {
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
public final class ScoriaDragTrailPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: ScoriaDragTrailPreferencesSnapshot
    @Published public private(set) var error: ScoriaDragTrailPreferencesError?

    private let store: ScoriaDragTrailPreferencesStore

    public init(store: ScoriaDragTrailPreferencesStore = UserDefaultsScoriaDragTrailPreferencesStore()) {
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

    public func setTrailStyle(_ style: ScoriaTrailStyle) {
        var next = snapshot
        next.trailStyle = style
        persist(next)
    }

    public func setTrailLengthPoints(_ length: Double) {
        var next = snapshot
        next.trailLengthPoints = ScoriaDragTrailBounds.clampTrailLengthPoints(length)
        persist(next)
    }

    public func setFadeOpacity(_ opacity: Double) {
        var next = snapshot
        next.fadeOpacity = ScoriaDragTrailBounds.clampFadeOpacity(opacity)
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

    private func persist(_ next: ScoriaDragTrailPreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct ScoriaDragTrailErrorBannerView: View {
    public let error: ScoriaDragTrailPreferencesError
    public let onDismiss: () -> Void

    public init(error: ScoriaDragTrailPreferencesError, onDismiss: @escaping () -> Void) {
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

public struct ScoriaDragTrailPreferencesCardView: View {
    @ObservedObject public var controller: ScoriaDragTrailPreferencesController

    public init(controller: ScoriaDragTrailPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Drag Trail")
                .font(.headline)

            if let error = controller.error {
                ScoriaDragTrailErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Style",
                selection: Binding(
                    get: { controller.snapshot.trailStyle },
                    set: { controller.setTrailStyle($0) }
                )
            ) {
                ForEach(ScoriaTrailStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Length: %.0f pt", controller.snapshot.trailLengthPoints))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.trailLengthPoints },
                        set: { controller.setTrailLengthPoints($0) }
                    ),
                    in: ScoriaDragTrailBounds.minTrailLengthPoints...ScoriaDragTrailBounds.maxTrailLengthPoints
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Fade Opacity: \(Int((controller.snapshot.fadeOpacity * 100.0).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.fadeOpacity },
                        set: { controller.setFadeOpacity($0) }
                    ),
                    in: ScoriaDragTrailBounds.minFadeOpacity...ScoriaDragTrailBounds.maxFadeOpacity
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
