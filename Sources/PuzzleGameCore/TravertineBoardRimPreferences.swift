import Foundation

public enum TravertineRimProfile: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case chamfered
    case stepped
    case rounded

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .chamfered:
            return "Chamfered"
        case .stepped:
            return "Stepped"
        case .rounded:
            return "Rounded"
        }
    }

    public var shadowSpreadMultiplier: Double {
        switch self {
        case .chamfered:
            return 1.0
        case .stepped:
            return 1.25
        case .rounded:
            return 0.85
        }
    }
}

public enum TravertineBoardRimBounds {
    public static let minRimThicknessPoints: Double = 1.0
    public static let maxRimThicknessPoints: Double = 12.0
    public static let defaultRimThicknessPoints: Double = 4.0

    public static let minWarmthOpacity: Double = 0.0
    public static let maxWarmthOpacity: Double = 1.0
    public static let defaultWarmthOpacity: Double = 0.65

    public static let defaultRimProfile: TravertineRimProfile = .chamfered
    public static let defaultAdaptiveContrastEnabled: Bool = true

    public static let minScaleFactor: Double = 0.5
    public static let maxScaleFactor: Double = 3.0

    public static func isValidRimThicknessPoints(_ value: Double) -> Bool {
        value.isFinite && value >= minRimThicknessPoints && value <= maxRimThicknessPoints
    }

    public static func clampRimThicknessPoints(_ value: Double) -> Double {
        guard value.isFinite else { return defaultRimThicknessPoints }
        let clamped = min(max(value, minRimThicknessPoints), maxRimThicknessPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidWarmthOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minWarmthOpacity && value <= maxWarmthOpacity
    }

    public static func clampWarmthOpacity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultWarmthOpacity }
        let clamped = min(max(value, minWarmthOpacity), maxWarmthOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct TravertineBoardRimPreferencesSnapshot: Codable, Equatable, Sendable {
    public var rimProfile: TravertineRimProfile
    public var rimThicknessPoints: Double
    public var warmthOpacity: Double
    public var adaptiveContrastEnabled: Bool

    public static let `default` = TravertineBoardRimPreferencesSnapshot(
        rimProfile: TravertineBoardRimBounds.defaultRimProfile,
        rimThicknessPoints: TravertineBoardRimBounds.defaultRimThicknessPoints,
        warmthOpacity: TravertineBoardRimBounds.defaultWarmthOpacity,
        adaptiveContrastEnabled: TravertineBoardRimBounds.defaultAdaptiveContrastEnabled
    )

    public init(
        rimProfile: TravertineRimProfile = TravertineBoardRimBounds.defaultRimProfile,
        rimThicknessPoints: Double = TravertineBoardRimBounds.defaultRimThicknessPoints,
        warmthOpacity: Double = TravertineBoardRimBounds.defaultWarmthOpacity,
        adaptiveContrastEnabled: Bool = TravertineBoardRimBounds.defaultAdaptiveContrastEnabled
    ) {
        self.rimProfile = rimProfile
        self.rimThicknessPoints = TravertineBoardRimBounds.clampRimThicknessPoints(rimThicknessPoints)
        self.warmthOpacity = TravertineBoardRimBounds.clampWarmthOpacity(warmthOpacity)
        self.adaptiveContrastEnabled = adaptiveContrastEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case rimProfile
        case rimThicknessPoints
        case warmthOpacity
        case adaptiveContrastEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedProfile = try container.decode(TravertineRimProfile.self, forKey: .rimProfile)
        let decodedThickness = try container.decode(Double.self, forKey: .rimThicknessPoints)
        let decodedOpacity = try container.decode(Double.self, forKey: .warmthOpacity)
        let decodedAdaptive = try container.decode(Bool.self, forKey: .adaptiveContrastEnabled)

        guard TravertineBoardRimBounds.isValidRimThicknessPoints(decodedThickness) else {
            throw DecodingError.dataCorruptedError(
                forKey: .rimThicknessPoints,
                in: container,
                debugDescription: "rimThicknessPoints must be finite and within [1.0, 12.0]."
            )
        }
        guard TravertineBoardRimBounds.isValidWarmthOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .warmthOpacity,
                in: container,
                debugDescription: "warmthOpacity must be finite and within [0.0, 1.0]."
            )
        }

        self.rimProfile = decodedProfile
        self.rimThicknessPoints = decodedThickness == 0.0 ? 0.0 : decodedThickness
        self.warmthOpacity = decodedOpacity == 0.0 ? 0.0 : decodedOpacity
        self.adaptiveContrastEnabled = decodedAdaptive
    }

    public func validated() -> TravertineBoardRimPreferencesSnapshot {
        TravertineBoardRimPreferencesSnapshot(
            rimProfile: rimProfile,
            rimThicknessPoints: rimThicknessPoints,
            warmthOpacity: warmthOpacity,
            adaptiveContrastEnabled: adaptiveContrastEnabled
        )
    }

    public func effectiveRimThickness(scaleFactor: Double, isCompactLayout: Bool) -> Double {
        let safeScale: Double
        if scaleFactor == .infinity {
            safeScale = TravertineBoardRimBounds.maxScaleFactor
        } else if scaleFactor == -.infinity {
            safeScale = TravertineBoardRimBounds.minScaleFactor
        } else if scaleFactor.isFinite {
            safeScale = min(max(scaleFactor, TravertineBoardRimBounds.minScaleFactor), TravertineBoardRimBounds.maxScaleFactor)
        } else {
            safeScale = 1.0
        }
        let layoutFactor = isCompactLayout ? 0.75 : 1.0
        let raw = rimThicknessPoints * safeScale * layoutFactor * rimProfile.shadowSpreadMultiplier
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        return raw == 0.0 ? 0.0 : raw
    }

    public func effectiveRimOpacity(ambientBrightness: Double) -> Double {
        guard warmthOpacity.isFinite, warmthOpacity > 0.0 else { return 0.0 }
        guard adaptiveContrastEnabled else {
            return TravertineBoardRimBounds.clampWarmthOpacity(warmthOpacity)
        }
        let safeBrightness: Double
        if ambientBrightness == .infinity {
            safeBrightness = 1.0
        } else if ambientBrightness == -.infinity {
            safeBrightness = 0.0
        } else if ambientBrightness.isFinite {
            safeBrightness = min(max(ambientBrightness, 0.0), 1.0)
        } else {
            safeBrightness = 0.5
        }
        let contrastMultiplier = 0.75 + (1.0 - safeBrightness) * 0.45
        let raw = warmthOpacity * contrastMultiplier
        guard raw.isFinite else { return 0.0 }
        let clamped = min(max(raw, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum TravertineBoardRimPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol TravertineBoardRimPreferencesStore: Sendable {
    func load() -> Result<TravertineBoardRimPreferencesSnapshot, TravertineBoardRimPreferencesError>
    func save(_ snapshot: TravertineBoardRimPreferencesSnapshot) -> Result<Void, TravertineBoardRimPreferencesError>
    func clear() -> Result<Void, TravertineBoardRimPreferencesError>
}

public final class InMemoryTravertineBoardRimPreferencesStore: TravertineBoardRimPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: TravertineBoardRimPreferencesSnapshot
    private var forcedSaveError: TravertineBoardRimPreferencesError?
    private var forcedLoadError: TravertineBoardRimPreferencesError?

    public init(initial: TravertineBoardRimPreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: TravertineBoardRimPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: TravertineBoardRimPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<TravertineBoardRimPreferencesSnapshot, TravertineBoardRimPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: TravertineBoardRimPreferencesSnapshot) -> Result<Void, TravertineBoardRimPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, TravertineBoardRimPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsTravertineBoardRimPreferencesStore: TravertineBoardRimPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.travertineBoardRimPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsTravertineBoardRimPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<TravertineBoardRimPreferencesSnapshot, TravertineBoardRimPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(TravertineBoardRimPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: TravertineBoardRimPreferencesSnapshot) -> Result<Void, TravertineBoardRimPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, TravertineBoardRimPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class TravertineBoardRimPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: TravertineBoardRimPreferencesSnapshot
    @Published public private(set) var error: TravertineBoardRimPreferencesError?

    private let store: any TravertineBoardRimPreferencesStore

    public init(store: any TravertineBoardRimPreferencesStore = UserDefaultsTravertineBoardRimPreferencesStore()) {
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

    public func setRimProfile(_ profile: TravertineRimProfile) {
        var next = snapshot
        next.rimProfile = profile
        apply(next)
    }

    public func setRimThicknessPoints(_ points: Double) {
        var next = snapshot
        next.rimThicknessPoints = TravertineBoardRimBounds.clampRimThicknessPoints(points)
        apply(next)
    }

    public func setWarmthOpacity(_ opacity: Double) {
        var next = snapshot
        next.warmthOpacity = TravertineBoardRimBounds.clampWarmthOpacity(opacity)
        apply(next)
    }

    public func setAdaptiveContrastEnabled(_ enabled: Bool) {
        var next = snapshot
        next.adaptiveContrastEnabled = enabled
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

    private func apply(_ candidate: TravertineBoardRimPreferencesSnapshot) {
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

public struct TravertineBoardRimErrorBannerView: View {
    public let error: TravertineBoardRimPreferencesError
    public let onDismiss: () -> Void

    public init(error: TravertineBoardRimPreferencesError, onDismiss: @escaping () -> Void) {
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
            return "Saved travertine board rim settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save travertine board rim settings: \(reason)"
        }
    }
}

public struct TravertineBoardRimCardView: View {
    @ObservedObject public var controller: TravertineBoardRimPreferencesController

    public init(controller: TravertineBoardRimPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Travertine Board Rim")
                .font(.headline)

            if let error = controller.error {
                TravertineBoardRimErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Rim Profile",
                selection: Binding(
                    get: { controller.snapshot.rimProfile },
                    set: { controller.setRimProfile($0) }
                )
            ) {
                ForEach(TravertineRimProfile.allCases) { profile in
                    Text(profile.displayName).tag(profile)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Thickness: \(String(format: "%.1fpt", controller.snapshot.rimThicknessPoints))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.rimThicknessPoints },
                        set: { controller.setRimThicknessPoints($0) }
                    ),
                    in: TravertineBoardRimBounds.minRimThicknessPoints...TravertineBoardRimBounds.maxRimThicknessPoints
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Warmth Opacity: \(Int((controller.snapshot.warmthOpacity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.warmthOpacity },
                        set: { controller.setWarmthOpacity($0) }
                    ),
                    in: TravertineBoardRimBounds.minWarmthOpacity...TravertineBoardRimBounds.maxWarmthOpacity
                )
            }

            Toggle(
                "Adaptive Contrast",
                isOn: Binding(
                    get: { controller.snapshot.adaptiveContrastEnabled },
                    set: { controller.setAdaptiveContrastEnabled($0) }
                )
            )

            Button("Reset Rim Defaults") {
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
