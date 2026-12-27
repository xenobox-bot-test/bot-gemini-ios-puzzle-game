import Foundation

public enum TourmalineGlowStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case soft
    case halo
    case prism

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .soft:
            return "Soft"
        case .halo:
            return "Halo"
        case .prism:
            return "Prism"
        }
    }

    public var radiusMultiplier: Double {
        switch self {
        case .soft:
            return 0.9
        case .halo:
            return 1.0
        case .prism:
            return 1.15
        }
    }
}

public enum TourmalineTileGlowBounds {
    public static let minGlowRadius: Double = 2.0
    public static let maxGlowRadius: Double = 24.0
    public static let defaultGlowRadius: Double = 10.0
    public static let maxEffectiveRadius: Double = 28.0

    public static let minBrightnessBoost: Double = 0.0
    public static let maxBrightnessBoost: Double = 0.5
    public static let defaultBrightnessBoost: Double = 0.2

    public static let minPowerLevel: Double = 0.0
    public static let maxPowerLevel: Double = 2.0

    public static let defaultGlowStyle: TourmalineGlowStyle = .halo
    public static let defaultDimWhenIdleEnabled: Bool = true

    public static func isValidGlowRadius(_ value: Double) -> Bool {
        value.isFinite && value >= minGlowRadius && value <= maxGlowRadius
    }

    public static func clampGlowRadius(_ value: Double) -> Double {
        guard value.isFinite else { return defaultGlowRadius }
        let clamped = min(max(value, minGlowRadius), maxGlowRadius)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidBrightnessBoost(_ value: Double) -> Bool {
        value.isFinite && value >= minBrightnessBoost && value <= maxBrightnessBoost
    }

    public static func clampBrightnessBoost(_ value: Double) -> Double {
        guard value.isFinite else { return defaultBrightnessBoost }
        let clamped = min(max(value, minBrightnessBoost), maxBrightnessBoost)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct TourmalineTileGlowPreferencesSnapshot: Codable, Equatable, Sendable {
    public var glowStyle: TourmalineGlowStyle
    public var glowRadius: Double
    public var brightnessBoost: Double
    public var dimWhenIdleEnabled: Bool

    public static let `default` = TourmalineTileGlowPreferencesSnapshot(
        glowStyle: TourmalineTileGlowBounds.defaultGlowStyle,
        glowRadius: TourmalineTileGlowBounds.defaultGlowRadius,
        brightnessBoost: TourmalineTileGlowBounds.defaultBrightnessBoost,
        dimWhenIdleEnabled: TourmalineTileGlowBounds.defaultDimWhenIdleEnabled
    )

    public init(
        glowStyle: TourmalineGlowStyle = TourmalineTileGlowBounds.defaultGlowStyle,
        glowRadius: Double = TourmalineTileGlowBounds.defaultGlowRadius,
        brightnessBoost: Double = TourmalineTileGlowBounds.defaultBrightnessBoost,
        dimWhenIdleEnabled: Bool = TourmalineTileGlowBounds.defaultDimWhenIdleEnabled
    ) {
        self.glowStyle = glowStyle
        self.glowRadius = TourmalineTileGlowBounds.clampGlowRadius(glowRadius)
        self.brightnessBoost = TourmalineTileGlowBounds.clampBrightnessBoost(brightnessBoost)
        self.dimWhenIdleEnabled = dimWhenIdleEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case glowStyle
        case glowRadius
        case brightnessBoost
        case dimWhenIdleEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedStyle = try container.decode(TourmalineGlowStyle.self, forKey: .glowStyle)
        let decodedRadius = try container.decode(Double.self, forKey: .glowRadius)
        let decodedBoost = try container.decode(Double.self, forKey: .brightnessBoost)
        let decodedDim = try container.decode(Bool.self, forKey: .dimWhenIdleEnabled)

        guard TourmalineTileGlowBounds.isValidGlowRadius(decodedRadius) else {
            throw DecodingError.dataCorruptedError(
                forKey: .glowRadius,
                in: container,
                debugDescription: "glowRadius must be finite and within [2.0, 24.0]."
            )
        }
        guard TourmalineTileGlowBounds.isValidBrightnessBoost(decodedBoost) else {
            throw DecodingError.dataCorruptedError(
                forKey: .brightnessBoost,
                in: container,
                debugDescription: "brightnessBoost must be finite and within [0.0, 0.5]."
            )
        }

        self.glowStyle = decodedStyle
        self.glowRadius = decodedRadius == 0.0 ? 0.0 : decodedRadius
        self.brightnessBoost = decodedBoost == 0.0 ? 0.0 : decodedBoost
        self.dimWhenIdleEnabled = decodedDim
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(glowStyle, forKey: .glowStyle)
        try container.encode(glowRadius == 0.0 ? 0.0 : glowRadius, forKey: .glowRadius)
        try container.encode(brightnessBoost == 0.0 ? 0.0 : brightnessBoost, forKey: .brightnessBoost)
        try container.encode(dimWhenIdleEnabled, forKey: .dimWhenIdleEnabled)
    }

    public func effectiveGlowRadius(powerLevel: Double, isIdle: Bool) -> Double {
        let baseRadius = TourmalineTileGlowBounds.clampGlowRadius(glowRadius)
        let safePower: Double
        if powerLevel == .infinity {
            safePower = TourmalineTileGlowBounds.maxPowerLevel
        } else if powerLevel == -.infinity {
            safePower = TourmalineTileGlowBounds.minPowerLevel
        } else if powerLevel.isFinite {
            safePower = min(max(powerLevel, TourmalineTileGlowBounds.minPowerLevel), TourmalineTileGlowBounds.maxPowerLevel)
        } else {
            safePower = 0.0
        }
        let idleFactor = (dimWhenIdleEnabled && isIdle) ? 0.6 : 1.0
        let raw = baseRadius * glowStyle.radiusMultiplier * (0.5 + safePower * 0.25) * idleFactor
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(raw, TourmalineTileGlowBounds.maxEffectiveRadius)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func effectiveBrightness(isIdle: Bool, isHighContrastActive: Bool) -> Double {
        let safeBoost = TourmalineTileGlowBounds.clampBrightnessBoost(brightnessBoost)
        let idleFactor = (dimWhenIdleEnabled && isIdle) ? 0.5 : 1.0
        let contrastFactor = isHighContrastActive ? 0.7 : 1.0
        let raw = safeBoost * idleFactor * contrastFactor
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        return raw == 0.0 ? 0.0 : raw
    }
}

public enum TourmalineTileGlowPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved tile glow preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save tile glow preferences: \(reason)"
        }
    }
}

public protocol TourmalineTileGlowPreferencesStore: Sendable {
    func load() -> Result<TourmalineTileGlowPreferencesSnapshot, TourmalineTileGlowPreferencesError>
    func save(_ snapshot: TourmalineTileGlowPreferencesSnapshot) -> Result<Void, TourmalineTileGlowPreferencesError>
    func clear() -> Result<Void, TourmalineTileGlowPreferencesError>
}

public final class UserDefaultsTourmalineTileGlowPreferencesStore: TourmalineTileGlowPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.tourmalineTileGlowPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsTourmalineTileGlowPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<TourmalineTileGlowPreferencesSnapshot, TourmalineTileGlowPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(TourmalineTileGlowPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: TourmalineTileGlowPreferencesSnapshot) -> Result<Void, TourmalineTileGlowPreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, TourmalineTileGlowPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryTourmalineTileGlowPreferencesStore: TourmalineTileGlowPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: TourmalineTileGlowPreferencesSnapshot?
    private var forcedLoadError: TourmalineTileGlowPreferencesError?
    private var forcedSaveError: TourmalineTileGlowPreferencesError?

    public init(initialSnapshot: TourmalineTileGlowPreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: TourmalineTileGlowPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: TourmalineTileGlowPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<TourmalineTileGlowPreferencesSnapshot, TourmalineTileGlowPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: TourmalineTileGlowPreferencesSnapshot) -> Result<Void, TourmalineTileGlowPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, TourmalineTileGlowPreferencesError> {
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
public final class TourmalineTileGlowPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: TourmalineTileGlowPreferencesSnapshot
    @Published public private(set) var error: TourmalineTileGlowPreferencesError?

    private let store: TourmalineTileGlowPreferencesStore

    public init(store: TourmalineTileGlowPreferencesStore = UserDefaultsTourmalineTileGlowPreferencesStore()) {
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

    public func setGlowStyle(_ style: TourmalineGlowStyle) {
        var next = snapshot
        next.glowStyle = style
        persist(next)
    }

    public func setGlowRadius(_ radius: Double) {
        var next = snapshot
        next.glowRadius = TourmalineTileGlowBounds.clampGlowRadius(radius)
        persist(next)
    }

    public func setBrightnessBoost(_ boost: Double) {
        var next = snapshot
        next.brightnessBoost = TourmalineTileGlowBounds.clampBrightnessBoost(boost)
        persist(next)
    }

    public func setDimWhenIdleEnabled(_ enabled: Bool) {
        var next = snapshot
        next.dimWhenIdleEnabled = enabled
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

    private func persist(_ next: TourmalineTileGlowPreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct TourmalineTileGlowErrorBannerView: View {
    public let error: TourmalineTileGlowPreferencesError
    public let onDismiss: () -> Void

    public init(error: TourmalineTileGlowPreferencesError, onDismiss: @escaping () -> Void) {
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

public struct TourmalineTileGlowPreferencesCardView: View {
    @ObservedObject public var controller: TourmalineTileGlowPreferencesController

    public init(controller: TourmalineTileGlowPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tile Glow")
                .font(.headline)

            if let error = controller.error {
                TourmalineTileGlowErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Style",
                selection: Binding(
                    get: { controller.snapshot.glowStyle },
                    set: { controller.setGlowStyle($0) }
                )
            ) {
                ForEach(TourmalineGlowStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Radius: %.0fpt", controller.snapshot.glowRadius))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.glowRadius },
                        set: { controller.setGlowRadius($0) }
                    ),
                    in: TourmalineTileGlowBounds.minGlowRadius...TourmalineTileGlowBounds.maxGlowRadius
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Brightness Boost: \(Int((controller.snapshot.brightnessBoost * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.brightnessBoost },
                        set: { controller.setBrightnessBoost($0) }
                    ),
                    in: TourmalineTileGlowBounds.minBrightnessBoost...TourmalineTileGlowBounds.maxBrightnessBoost
                )
            }

            Toggle(
                "Dim When Idle",
                isOn: Binding(
                    get: { controller.snapshot.dimWhenIdleEnabled },
                    set: { controller.setDimWhenIdleEnabled($0) }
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
