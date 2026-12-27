import Foundation

public enum LimestoneRippleStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case concentric
    case feathered
    case crisp

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .concentric:
            return "Concentric"
        case .feathered:
            return "Feathered"
        case .crisp:
            return "Crisp"
        }
    }

    public var edgeSoftness: Double {
        switch self {
        case .concentric:
            return 0.55
        case .feathered:
            return 0.85
        case .crisp:
            return 0.25
        }
    }
}

public enum LimestoneDustRippleBounds {
    public static let minRippleRadiusPoints: Double = 8.0
    public static let maxRippleRadiusPoints: Double = 72.0
    public static let defaultRippleRadiusPoints: Double = 32.0

    public static let minRippleIntensity: Double = 0.0
    public static let maxRippleIntensity: Double = 1.0
    public static let defaultRippleIntensity: Double = 0.50

    public static let defaultRippleStyle: LimestoneRippleStyle = .concentric
    public static let defaultHapticSyncEnabled: Bool = false

    public static let maxDropImpact: Double = 2.0

    public static func isValidRippleRadiusPoints(_ value: Double) -> Bool {
        value.isFinite && value >= minRippleRadiusPoints && value <= maxRippleRadiusPoints
    }

    public static func clampRippleRadiusPoints(_ value: Double) -> Double {
        guard value.isFinite else { return defaultRippleRadiusPoints }
        let clamped = min(max(value, minRippleRadiusPoints), maxRippleRadiusPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidRippleIntensity(_ value: Double) -> Bool {
        value.isFinite && value >= minRippleIntensity && value <= maxRippleIntensity
    }

    public static func clampRippleIntensity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultRippleIntensity }
        let clamped = min(max(value, minRippleIntensity), maxRippleIntensity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct LimestoneDustRipplePreferencesSnapshot: Codable, Equatable, Sendable {
    public var rippleStyle: LimestoneRippleStyle
    public var rippleRadiusPoints: Double
    public var rippleIntensity: Double
    public var hapticSyncEnabled: Bool

    public static let `default` = LimestoneDustRipplePreferencesSnapshot(
        rippleStyle: LimestoneDustRippleBounds.defaultRippleStyle,
        rippleRadiusPoints: LimestoneDustRippleBounds.defaultRippleRadiusPoints,
        rippleIntensity: LimestoneDustRippleBounds.defaultRippleIntensity,
        hapticSyncEnabled: LimestoneDustRippleBounds.defaultHapticSyncEnabled
    )

    public init(
        rippleStyle: LimestoneRippleStyle = LimestoneDustRippleBounds.defaultRippleStyle,
        rippleRadiusPoints: Double = LimestoneDustRippleBounds.defaultRippleRadiusPoints,
        rippleIntensity: Double = LimestoneDustRippleBounds.defaultRippleIntensity,
        hapticSyncEnabled: Bool = LimestoneDustRippleBounds.defaultHapticSyncEnabled
    ) {
        self.rippleStyle = rippleStyle
        self.rippleRadiusPoints = LimestoneDustRippleBounds.clampRippleRadiusPoints(rippleRadiusPoints)
        self.rippleIntensity = LimestoneDustRippleBounds.clampRippleIntensity(rippleIntensity)
        self.hapticSyncEnabled = hapticSyncEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case rippleStyle
        case rippleRadiusPoints
        case rippleIntensity
        case hapticSyncEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedStyle = try container.decode(LimestoneRippleStyle.self, forKey: .rippleStyle)
        let decodedRadius = try container.decode(Double.self, forKey: .rippleRadiusPoints)
        let decodedIntensity = try container.decode(Double.self, forKey: .rippleIntensity)
        let decodedHaptic = try container.decode(Bool.self, forKey: .hapticSyncEnabled)

        guard LimestoneDustRippleBounds.isValidRippleRadiusPoints(decodedRadius) else {
            throw DecodingError.dataCorruptedError(
                forKey: .rippleRadiusPoints,
                in: container,
                debugDescription: "rippleRadiusPoints must be finite and within [8.0, 72.0]."
            )
        }
        guard LimestoneDustRippleBounds.isValidRippleIntensity(decodedIntensity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .rippleIntensity,
                in: container,
                debugDescription: "rippleIntensity must be finite and within [0.0, 1.0]."
            )
        }

        self.rippleStyle = decodedStyle
        self.rippleRadiusPoints = decodedRadius == 0.0 ? 0.0 : decodedRadius
        self.rippleIntensity = decodedIntensity == 0.0 ? 0.0 : decodedIntensity
        self.hapticSyncEnabled = decodedHaptic
    }

    public func validated() -> LimestoneDustRipplePreferencesSnapshot {
        LimestoneDustRipplePreferencesSnapshot(
            rippleStyle: rippleStyle,
            rippleRadiusPoints: rippleRadiusPoints,
            rippleIntensity: rippleIntensity,
            hapticSyncEnabled: hapticSyncEnabled
        )
    }

    public func effectiveRadiusPoints(dropImpact: Double, elapsedSeconds: Double) -> Double {
        let safeImpact: Double
        if dropImpact == .infinity {
            safeImpact = LimestoneDustRippleBounds.maxDropImpact
        } else if dropImpact == -.infinity {
            safeImpact = 0.0
        } else if dropImpact.isFinite {
            safeImpact = min(max(dropImpact, 0.0), LimestoneDustRippleBounds.maxDropImpact)
        } else {
            safeImpact = 0.0
        }
        let safeElapsed: Double
        if elapsedSeconds == .infinity {
            safeElapsed = 1.0
        } else if elapsedSeconds == -.infinity {
            safeElapsed = 0.0
        } else if elapsedSeconds.isFinite {
            safeElapsed = max(elapsedSeconds, 0.0)
        } else {
            safeElapsed = 0.0
        }
        let expansion = min(safeElapsed, 1.0)
        let raw = rippleRadiusPoints * (0.5 + safeImpact * 0.25) * expansion
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        return raw == 0.0 ? 0.0 : raw
    }

    public func effectiveRippleOpacity(elapsedSeconds: Double, totalDurationSeconds: Double) -> Double {
        guard rippleIntensity.isFinite, rippleIntensity > 0.0 else { return 0.0 }
        guard elapsedSeconds.isFinite, totalDurationSeconds.isFinite, totalDurationSeconds > 0.0 else { return 0.0 }
        let safeElapsed = min(max(elapsedSeconds, 0.0), totalDurationSeconds)
        let progress = safeElapsed / totalDurationSeconds
        let fade = 1.0 - progress
        let raw = rippleIntensity * fade * (1.0 - rippleStyle.edgeSoftness * 0.2)
        guard raw.isFinite else { return 0.0 }
        let clamped = min(max(raw, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum LimestoneDustRipplePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol LimestoneDustRipplePreferencesStore: Sendable {
    func load() -> Result<LimestoneDustRipplePreferencesSnapshot, LimestoneDustRipplePreferencesError>
    func save(_ snapshot: LimestoneDustRipplePreferencesSnapshot) -> Result<Void, LimestoneDustRipplePreferencesError>
    func clear() -> Result<Void, LimestoneDustRipplePreferencesError>
}

public final class InMemoryLimestoneDustRipplePreferencesStore: LimestoneDustRipplePreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: LimestoneDustRipplePreferencesSnapshot
    private var forcedSaveError: LimestoneDustRipplePreferencesError?
    private var forcedLoadError: LimestoneDustRipplePreferencesError?

    public init(initial: LimestoneDustRipplePreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: LimestoneDustRipplePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: LimestoneDustRipplePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<LimestoneDustRipplePreferencesSnapshot, LimestoneDustRipplePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: LimestoneDustRipplePreferencesSnapshot) -> Result<Void, LimestoneDustRipplePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, LimestoneDustRipplePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsLimestoneDustRipplePreferencesStore: LimestoneDustRipplePreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.limestoneDustRipplePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsLimestoneDustRipplePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<LimestoneDustRipplePreferencesSnapshot, LimestoneDustRipplePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(LimestoneDustRipplePreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: LimestoneDustRipplePreferencesSnapshot) -> Result<Void, LimestoneDustRipplePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, LimestoneDustRipplePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class LimestoneDustRipplePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: LimestoneDustRipplePreferencesSnapshot
    @Published public private(set) var error: LimestoneDustRipplePreferencesError?

    private let store: any LimestoneDustRipplePreferencesStore

    public init(store: any LimestoneDustRipplePreferencesStore = UserDefaultsLimestoneDustRipplePreferencesStore()) {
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

    public func setRippleStyle(_ style: LimestoneRippleStyle) {
        var next = snapshot
        next.rippleStyle = style
        apply(next)
    }

    public func setRippleRadiusPoints(_ radius: Double) {
        var next = snapshot
        next.rippleRadiusPoints = LimestoneDustRippleBounds.clampRippleRadiusPoints(radius)
        apply(next)
    }

    public func setRippleIntensity(_ intensity: Double) {
        var next = snapshot
        next.rippleIntensity = LimestoneDustRippleBounds.clampRippleIntensity(intensity)
        apply(next)
    }

    public func setHapticSyncEnabled(_ enabled: Bool) {
        var next = snapshot
        next.hapticSyncEnabled = enabled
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

    private func apply(_ candidate: LimestoneDustRipplePreferencesSnapshot) {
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

public struct LimestoneDustRippleErrorBannerView: View {
    public let error: LimestoneDustRipplePreferencesError
    public let onDismiss: () -> Void

    public init(error: LimestoneDustRipplePreferencesError, onDismiss: @escaping () -> Void) {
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
            return "Saved limestone dust ripple settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save limestone dust ripple settings: \(reason)"
        }
    }
}

public struct LimestoneDustRippleCardView: View {
    @ObservedObject public var controller: LimestoneDustRipplePreferencesController

    public init(controller: LimestoneDustRipplePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Limestone Dust Ripple")
                .font(.headline)

            if let error = controller.error {
                LimestoneDustRippleErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Ripple Style",
                selection: Binding(
                    get: { controller.snapshot.rippleStyle },
                    set: { controller.setRippleStyle($0) }
                )
            ) {
                ForEach(LimestoneRippleStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Radius: \(String(format: "%.0fpt", controller.snapshot.rippleRadiusPoints))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.rippleRadiusPoints },
                        set: { controller.setRippleRadiusPoints($0) }
                    ),
                    in: LimestoneDustRippleBounds.minRippleRadiusPoints...LimestoneDustRippleBounds.maxRippleRadiusPoints
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Intensity: \(Int((controller.snapshot.rippleIntensity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.rippleIntensity },
                        set: { controller.setRippleIntensity($0) }
                    ),
                    in: LimestoneDustRippleBounds.minRippleIntensity...LimestoneDustRippleBounds.maxRippleIntensity
                )
            }

            Toggle(
                "Sync with Haptics",
                isOn: Binding(
                    get: { controller.snapshot.hapticSyncEnabled },
                    set: { controller.setHapticSyncEnabled($0) }
                )
            )

            Button("Reset Ripple Defaults") {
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
