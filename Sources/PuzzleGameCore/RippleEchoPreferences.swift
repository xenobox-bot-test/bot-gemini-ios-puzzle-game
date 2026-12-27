import Foundation

public enum RippleEchoBounds {
    public static let minDurationMs: Int = 150
    public static let maxDurationMs: Int = 900
    public static let defaultDurationMs: Int = 420

    public static let minMaxRadiusPoints: Int = 20
    public static let maxMaxRadiusPoints: Int = 120
    public static let defaultMaxRadiusPoints: Int = 64

    public static func isValidDurationMs(_ value: Int) -> Bool {
        value >= minDurationMs && value <= maxDurationMs
    }

    public static func clampDurationMs(_ value: Int) -> Int {
        Swift.min(maxDurationMs, Swift.max(minDurationMs, value))
    }

    public static func isValidMaxRadiusPoints(_ value: Int) -> Bool {
        value >= minMaxRadiusPoints && value <= maxMaxRadiusPoints
    }

    public static func clampMaxRadiusPoints(_ value: Int) -> Int {
        Swift.min(maxMaxRadiusPoints, Swift.max(minMaxRadiusPoints, value))
    }
}

public enum RippleEchoIntensity: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case whisper
    case normal
    case bold

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .whisper:
            return "Whisper"
        case .normal:
            return "Normal"
        case .bold:
            return "Bold"
        }
    }

    public var peakOpacity: Double {
        switch self {
        case .whisper:
            return 0.25
        case .normal:
            return 0.50
        case .bold:
            return 0.80
        }
    }
}

public struct RippleEchoRingState: Equatable, Sendable {
    public let radiusPoints: Double
    public let opacity: Double

    public init(radiusPoints: Double, opacity: Double) {
        self.radiusPoints = radiusPoints
        self.opacity = opacity
    }
}

public struct RippleEchoPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let intensity: RippleEchoIntensity
    public let durationMs: Int
    public let maxRadiusPoints: Int
    public let onlyOnMerge: Bool

    public init(
        isEnabled: Bool = true,
        intensity: RippleEchoIntensity = .normal,
        durationMs: Int = RippleEchoBounds.defaultDurationMs,
        maxRadiusPoints: Int = RippleEchoBounds.defaultMaxRadiusPoints,
        onlyOnMerge: Bool = false
    ) {
        self.isEnabled = isEnabled
        self.intensity = intensity
        self.durationMs = RippleEchoBounds.clampDurationMs(durationMs)
        self.maxRadiusPoints = RippleEchoBounds.clampMaxRadiusPoints(maxRadiusPoints)
        self.onlyOnMerge = onlyOnMerge
    }

    public static let `default` = RippleEchoPreferencesSnapshot()

    public func ringState(elapsedMs: Double, isMerge: Bool) -> RippleEchoRingState? {
        guard isEnabled, elapsedMs.isFinite, elapsedMs >= 0 else {
            return nil
        }
        if onlyOnMerge && !isMerge {
            return nil
        }
        let duration = Double(durationMs)
        guard duration.isFinite, duration > 0, elapsedMs <= duration else {
            return nil
        }
        let progress = Swift.min(1.0, Swift.max(0.0, elapsedMs / duration))
        let eased = 1.0 - (1.0 - progress) * (1.0 - progress)
        let radius = eased * Double(maxRadiusPoints)
        let opacity = (1.0 - progress) * intensity.peakOpacity
        guard radius.isFinite, opacity.isFinite else {
            return nil
        }
        let normalizedRadius = abs(radius) < 1e-12 ? 0 : radius
        let normalizedOpacity = abs(opacity) < 1e-12 ? 0 : opacity
        return RippleEchoRingState(radiusPoints: normalizedRadius, opacity: normalizedOpacity)
    }

    public func validated() -> RippleEchoPreferencesSnapshot {
        RippleEchoPreferencesSnapshot(
            isEnabled: isEnabled,
            intensity: intensity,
            durationMs: durationMs,
            maxRadiusPoints: maxRadiusPoints,
            onlyOnMerge: onlyOnMerge
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case intensity
        case durationMs
        case maxRadiusPoints
        case onlyOnMerge
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let intensity = try container.decode(RippleEchoIntensity.self, forKey: .intensity)
        let durationMs = try container.decode(Int.self, forKey: .durationMs)
        let maxRadiusPoints = try container.decode(Int.self, forKey: .maxRadiusPoints)
        let onlyOnMerge = try container.decode(Bool.self, forKey: .onlyOnMerge)

        guard RippleEchoBounds.isValidDurationMs(durationMs) else {
            throw DecodingError.dataCorruptedError(forKey: .durationMs, in: container, debugDescription: "durationMs out of range")
        }
        guard RippleEchoBounds.isValidMaxRadiusPoints(maxRadiusPoints) else {
            throw DecodingError.dataCorruptedError(forKey: .maxRadiusPoints, in: container, debugDescription: "maxRadiusPoints out of range")
        }

        self.isEnabled = isEnabled
        self.intensity = intensity
        self.durationMs = durationMs
        self.maxRadiusPoints = maxRadiusPoints
        self.onlyOnMerge = onlyOnMerge
    }
}

public enum RippleEchoPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved ripple echo preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save ripple echo preferences: \(reason)"
        }
    }
}

public protocol RippleEchoPreferencesStore: AnyObject {
    func load() -> Result<RippleEchoPreferencesSnapshot?, RippleEchoPreferencesError>
    func save(_ snapshot: RippleEchoPreferencesSnapshot) -> Result<Void, RippleEchoPreferencesError>
    func clear() -> Result<Void, RippleEchoPreferencesError>
}

public final class InMemoryRippleEchoPreferencesStore: RippleEchoPreferencesStore {
    private var stored: RippleEchoPreferencesSnapshot?
    public var nextLoadError: RippleEchoPreferencesError?
    public var nextSaveError: RippleEchoPreferencesError?
    public var nextClearError: RippleEchoPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: RippleEchoPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<RippleEchoPreferencesSnapshot?, RippleEchoPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: RippleEchoPreferencesSnapshot) -> Result<Void, RippleEchoPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, RippleEchoPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsRippleEchoPreferencesStore: RippleEchoPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.rippleEchoPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsRippleEchoPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<RippleEchoPreferencesSnapshot?, RippleEchoPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(RippleEchoPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: RippleEchoPreferencesSnapshot) -> Result<Void, RippleEchoPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, RippleEchoPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class RippleEchoPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: RippleEchoPreferencesSnapshot
    @Published public private(set) var error: RippleEchoPreferencesError?

    private let store: RippleEchoPreferencesStore

    public init(store: RippleEchoPreferencesStore = UserDefaultsRippleEchoPreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded ?? .default
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    @discardableResult
    public func setEnabled(_ value: Bool) -> Bool {
        apply(RippleEchoPreferencesSnapshot(
            isEnabled: value,
            intensity: snapshot.intensity,
            durationMs: snapshot.durationMs,
            maxRadiusPoints: snapshot.maxRadiusPoints,
            onlyOnMerge: snapshot.onlyOnMerge
        ))
    }

    @discardableResult
    public func setIntensity(_ value: RippleEchoIntensity) -> Bool {
        apply(RippleEchoPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            intensity: value,
            durationMs: snapshot.durationMs,
            maxRadiusPoints: snapshot.maxRadiusPoints,
            onlyOnMerge: snapshot.onlyOnMerge
        ))
    }

    @discardableResult
    public func setDurationMs(_ value: Int) -> Bool {
        apply(RippleEchoPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            intensity: snapshot.intensity,
            durationMs: value,
            maxRadiusPoints: snapshot.maxRadiusPoints,
            onlyOnMerge: snapshot.onlyOnMerge
        ))
    }

    @discardableResult
    public func setMaxRadiusPoints(_ value: Int) -> Bool {
        apply(RippleEchoPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            intensity: snapshot.intensity,
            durationMs: snapshot.durationMs,
            maxRadiusPoints: value,
            onlyOnMerge: snapshot.onlyOnMerge
        ))
    }

    @discardableResult
    public func setOnlyOnMerge(_ value: Bool) -> Bool {
        apply(RippleEchoPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            intensity: snapshot.intensity,
            durationMs: snapshot.durationMs,
            maxRadiusPoints: snapshot.maxRadiusPoints,
            onlyOnMerge: value
        ))
    }

    @discardableResult
    public func reset() -> Bool {
        switch store.clear() {
        case .success:
            snapshot = .default
            error = nil
            return true
        case .failure(let clearError):
            error = clearError
            return false
        }
    }

    public func dismissError() {
        error = nil
    }

    private func apply(_ candidate: RippleEchoPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        switch store.save(candidate) {
        case .success:
            snapshot = candidate
            error = nil
            return true
        case .failure(let saveError):
            error = saveError
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct RippleEchoPreferencesErrorBannerView: View {
    public let message: String
    public let onDismiss: () -> Void

    public init(message: String, onDismiss: @escaping () -> Void) {
        self.message = message
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 12) {
            Text(message)
                .font(.footnote)
                .foregroundColor(.primary)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote.weight(.semibold))
        }
        .padding(12)
        .background(Color.red.opacity(0.12))
        .cornerRadius(10)
    }
}

public struct RippleEchoPreferencesCardView: View {
    @ObservedObject private var controller: RippleEchoPreferencesController

    public init(controller: RippleEchoPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Ripple Echo")
                .font(.headline)

            if let error = controller.error {
                RippleEchoPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Enable Ripple Echo",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Intensity",
                selection: Binding(
                    get: { controller.snapshot.intensity },
                    set: { controller.setIntensity($0) }
                )
            ) {
                ForEach(RippleEchoIntensity.allCases) { intensity in
                    Text(intensity.displayName).tag(intensity)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.durationMs },
                    set: { controller.setDurationMs($0) }
                ),
                in: RippleEchoBounds.minDurationMs...RippleEchoBounds.maxDurationMs,
                step: 30
            ) {
                Text("Duration: \(controller.snapshot.durationMs) ms")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.maxRadiusPoints },
                    set: { controller.setMaxRadiusPoints($0) }
                ),
                in: RippleEchoBounds.minMaxRadiusPoints...RippleEchoBounds.maxMaxRadiusPoints,
                step: 4
            ) {
                Text("Max Radius: \(controller.snapshot.maxRadiusPoints) pt")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Only On Merge",
                isOn: Binding(
                    get: { controller.snapshot.onlyOnMerge },
                    set: { controller.setOnlyOnMerge($0) }
                )
            )
            .disabled(!controller.snapshot.isEnabled)

            HStack {
                Spacer()
                Button("Reset Defaults") {
                    controller.reset()
                }
                .font(.subheadline)
            }
        }
        .padding(16)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(14)
    }
}
#endif
