import Foundation

public enum DuniteSnapCurve: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case spring
    case linear
    case easeOut

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .spring:
            return "Spring"
        case .linear:
            return "Linear"
        case .easeOut:
            return "Ease Out"
        }
    }

    public var durationMultiplier: Double {
        switch self {
        case .spring:
            return 1.15
        case .linear:
            return 0.9
        case .easeOut:
            return 1.0
        }
    }
}

public enum DuniteTileSnapBounds {
    public static let minSnapDurationSeconds: Double = 0.05
    public static let maxSnapDurationSeconds: Double = 0.5
    public static let defaultSnapDurationSeconds: Double = 0.18
    public static let maxEffectiveDurationSeconds: Double = 0.6

    public static let minMagnetRadiusPoints: Double = 4.0
    public static let maxMagnetRadiusPoints: Double = 32.0
    public static let defaultMagnetRadiusPoints: Double = 14.0

    public static let minTileSizePoints: Double = 24.0
    public static let maxTileSizePoints: Double = 128.0
    public static let defaultTileSizePoints: Double = 64.0

    public static let defaultSnapCurve: DuniteSnapCurve = .spring
    public static let defaultRespectReduceMotionEnabled: Bool = true

    public static func isValidSnapDurationSeconds(_ value: Double) -> Bool {
        value.isFinite && value >= minSnapDurationSeconds && value <= maxSnapDurationSeconds
    }

    public static func clampSnapDurationSeconds(_ value: Double) -> Double {
        guard value.isFinite else { return defaultSnapDurationSeconds }
        let clamped = min(max(value, minSnapDurationSeconds), maxSnapDurationSeconds)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidMagnetRadiusPoints(_ value: Double) -> Bool {
        value.isFinite && value >= minMagnetRadiusPoints && value <= maxMagnetRadiusPoints
    }

    public static func clampMagnetRadiusPoints(_ value: Double) -> Double {
        guard value.isFinite else { return defaultMagnetRadiusPoints }
        let clamped = min(max(value, minMagnetRadiusPoints), maxMagnetRadiusPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct DuniteTileSnapPreferencesSnapshot: Codable, Equatable, Sendable {
    public var snapCurve: DuniteSnapCurve
    public var snapDurationSeconds: Double
    public var magnetRadiusPoints: Double
    public var respectReduceMotionEnabled: Bool

    public static let `default` = DuniteTileSnapPreferencesSnapshot(
        snapCurve: DuniteTileSnapBounds.defaultSnapCurve,
        snapDurationSeconds: DuniteTileSnapBounds.defaultSnapDurationSeconds,
        magnetRadiusPoints: DuniteTileSnapBounds.defaultMagnetRadiusPoints,
        respectReduceMotionEnabled: DuniteTileSnapBounds.defaultRespectReduceMotionEnabled
    )

    public init(
        snapCurve: DuniteSnapCurve = DuniteTileSnapBounds.defaultSnapCurve,
        snapDurationSeconds: Double = DuniteTileSnapBounds.defaultSnapDurationSeconds,
        magnetRadiusPoints: Double = DuniteTileSnapBounds.defaultMagnetRadiusPoints,
        respectReduceMotionEnabled: Bool = DuniteTileSnapBounds.defaultRespectReduceMotionEnabled
    ) {
        self.snapCurve = snapCurve
        self.snapDurationSeconds = DuniteTileSnapBounds.clampSnapDurationSeconds(snapDurationSeconds)
        self.magnetRadiusPoints = DuniteTileSnapBounds.clampMagnetRadiusPoints(magnetRadiusPoints)
        self.respectReduceMotionEnabled = respectReduceMotionEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case snapCurve
        case snapDurationSeconds
        case magnetRadiusPoints
        case respectReduceMotionEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedCurve = try container.decode(DuniteSnapCurve.self, forKey: .snapCurve)
        let decodedDuration = try container.decode(Double.self, forKey: .snapDurationSeconds)
        let decodedRadius = try container.decode(Double.self, forKey: .magnetRadiusPoints)
        let decodedReduceMotion = try container.decode(Bool.self, forKey: .respectReduceMotionEnabled)

        guard DuniteTileSnapBounds.isValidSnapDurationSeconds(decodedDuration) else {
            throw DecodingError.dataCorruptedError(
                forKey: .snapDurationSeconds,
                in: container,
                debugDescription: "snapDurationSeconds must be finite and within [0.05, 0.5]."
            )
        }
        guard DuniteTileSnapBounds.isValidMagnetRadiusPoints(decodedRadius) else {
            throw DecodingError.dataCorruptedError(
                forKey: .magnetRadiusPoints,
                in: container,
                debugDescription: "magnetRadiusPoints must be finite and within [4.0, 32.0]."
            )
        }

        self.snapCurve = decodedCurve
        self.snapDurationSeconds = decodedDuration == 0.0 ? 0.0 : decodedDuration
        self.magnetRadiusPoints = decodedRadius == 0.0 ? 0.0 : decodedRadius
        self.respectReduceMotionEnabled = decodedReduceMotion
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(snapCurve, forKey: .snapCurve)
        try container.encode(snapDurationSeconds == 0.0 ? 0.0 : snapDurationSeconds, forKey: .snapDurationSeconds)
        try container.encode(magnetRadiusPoints == 0.0 ? 0.0 : magnetRadiusPoints, forKey: .magnetRadiusPoints)
        try container.encode(respectReduceMotionEnabled, forKey: .respectReduceMotionEnabled)
    }

    public func effectiveSnapDurationSeconds(isReduceMotionActive: Bool) -> Double {
        if respectReduceMotionEnabled && isReduceMotionActive {
            return 0.0
        }
        let baseDuration = DuniteTileSnapBounds.clampSnapDurationSeconds(snapDurationSeconds)
        let raw = baseDuration * snapCurve.durationMultiplier
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(raw, DuniteTileSnapBounds.maxEffectiveDurationSeconds)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func effectiveMagnetRadiusPoints(tileSizePoints: Double) -> Double {
        let baseRadius = DuniteTileSnapBounds.clampMagnetRadiusPoints(magnetRadiusPoints)
        let safeTileSize: Double
        if tileSizePoints == .infinity {
            safeTileSize = DuniteTileSnapBounds.maxTileSizePoints
        } else if tileSizePoints == -.infinity {
            safeTileSize = DuniteTileSnapBounds.minTileSizePoints
        } else if tileSizePoints.isFinite {
            safeTileSize = min(max(tileSizePoints, DuniteTileSnapBounds.minTileSizePoints), DuniteTileSnapBounds.maxTileSizePoints)
        } else {
            safeTileSize = DuniteTileSnapBounds.defaultTileSizePoints
        }
        let scale = safeTileSize / DuniteTileSnapBounds.defaultTileSizePoints
        let raw = baseRadius * scale
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(max(raw, DuniteTileSnapBounds.minMagnetRadiusPoints), DuniteTileSnapBounds.maxMagnetRadiusPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum DuniteTileSnapPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved tile snap preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save tile snap preferences: \(reason)"
        }
    }
}

public protocol DuniteTileSnapPreferencesStore: Sendable {
    func load() -> Result<DuniteTileSnapPreferencesSnapshot, DuniteTileSnapPreferencesError>
    func save(_ snapshot: DuniteTileSnapPreferencesSnapshot) -> Result<Void, DuniteTileSnapPreferencesError>
    func clear() -> Result<Void, DuniteTileSnapPreferencesError>
}

public final class UserDefaultsDuniteTileSnapPreferencesStore: DuniteTileSnapPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.duniteTileSnapPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsDuniteTileSnapPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<DuniteTileSnapPreferencesSnapshot, DuniteTileSnapPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(DuniteTileSnapPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: DuniteTileSnapPreferencesSnapshot) -> Result<Void, DuniteTileSnapPreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, DuniteTileSnapPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryDuniteTileSnapPreferencesStore: DuniteTileSnapPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: DuniteTileSnapPreferencesSnapshot?
    private var forcedLoadError: DuniteTileSnapPreferencesError?
    private var forcedSaveError: DuniteTileSnapPreferencesError?

    public init(initialSnapshot: DuniteTileSnapPreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: DuniteTileSnapPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: DuniteTileSnapPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<DuniteTileSnapPreferencesSnapshot, DuniteTileSnapPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: DuniteTileSnapPreferencesSnapshot) -> Result<Void, DuniteTileSnapPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, DuniteTileSnapPreferencesError> {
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
public final class DuniteTileSnapPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: DuniteTileSnapPreferencesSnapshot
    @Published public private(set) var error: DuniteTileSnapPreferencesError?

    private let store: DuniteTileSnapPreferencesStore

    public init(store: DuniteTileSnapPreferencesStore = UserDefaultsDuniteTileSnapPreferencesStore()) {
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

    public func setSnapCurve(_ curve: DuniteSnapCurve) {
        var next = snapshot
        next.snapCurve = curve
        persist(next)
    }

    public func setSnapDurationSeconds(_ seconds: Double) {
        var next = snapshot
        next.snapDurationSeconds = DuniteTileSnapBounds.clampSnapDurationSeconds(seconds)
        persist(next)
    }

    public func setMagnetRadiusPoints(_ points: Double) {
        var next = snapshot
        next.magnetRadiusPoints = DuniteTileSnapBounds.clampMagnetRadiusPoints(points)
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

    private func persist(_ next: DuniteTileSnapPreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct DuniteTileSnapErrorBannerView: View {
    public let error: DuniteTileSnapPreferencesError
    public let onDismiss: () -> Void

    public init(error: DuniteTileSnapPreferencesError, onDismiss: @escaping () -> Void) {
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

public struct DuniteTileSnapPreferencesCardView: View {
    @ObservedObject public var controller: DuniteTileSnapPreferencesController

    public init(controller: DuniteTileSnapPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tile Snap")
                .font(.headline)

            if let error = controller.error {
                DuniteTileSnapErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Curve",
                selection: Binding(
                    get: { controller.snapshot.snapCurve },
                    set: { controller.setSnapCurve($0) }
                )
            ) {
                ForEach(DuniteSnapCurve.allCases) { curve in
                    Text(curve.displayName).tag(curve)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Duration: %.2fs", controller.snapshot.snapDurationSeconds))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.snapDurationSeconds },
                        set: { controller.setSnapDurationSeconds($0) }
                    ),
                    in: DuniteTileSnapBounds.minSnapDurationSeconds...DuniteTileSnapBounds.maxSnapDurationSeconds
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Magnet Radius: %.0f pt", controller.snapshot.magnetRadiusPoints))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.magnetRadiusPoints },
                        set: { controller.setMagnetRadiusPoints($0) }
                    ),
                    in: DuniteTileSnapBounds.minMagnetRadiusPoints...DuniteTileSnapBounds.maxMagnetRadiusPoints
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
