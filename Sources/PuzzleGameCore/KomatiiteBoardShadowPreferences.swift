import Foundation

public enum KomatiiteShadowStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case soft
    case crisp
    case layered

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .soft:
            return "Soft"
        case .crisp:
            return "Crisp"
        case .layered:
            return "Layered"
        }
    }

    public var radiusMultiplier: Double {
        switch self {
        case .soft:
            return 1.0
        case .crisp:
            return 0.75
        case .layered:
            return 1.25
        }
    }
}

public enum KomatiiteBoardShadowBounds {
    public static let minBlurRadius: Double = 0.0
    public static let maxBlurRadius: Double = 24.0
    public static let defaultBlurRadius: Double = 8.0
    public static let maxEffectiveBlurRadius: Double = 30.0

    public static let minOpacity: Double = 0.0
    public static let maxOpacity: Double = 1.0
    public static let defaultOpacity: Double = 0.35

    public static let minAmbientLevel: Double = 0.0
    public static let maxAmbientLevel: Double = 1.0

    public static let defaultShadowStyle: KomatiiteShadowStyle = .soft
    public static let defaultRespectHighContrastEnabled: Bool = true

    public static func isValidBlurRadius(_ value: Double) -> Bool {
        value.isFinite && value >= minBlurRadius && value <= maxBlurRadius
    }

    public static func clampBlurRadius(_ value: Double) -> Double {
        guard value.isFinite else { return defaultBlurRadius }
        let clamped = min(max(value, minBlurRadius), maxBlurRadius)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minOpacity && value <= maxOpacity
    }

    public static func clampOpacity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultOpacity }
        let clamped = min(max(value, minOpacity), maxOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct KomatiiteBoardShadowPreferencesSnapshot: Codable, Equatable, Sendable {
    public var shadowStyle: KomatiiteShadowStyle
    public var blurRadius: Double
    public var opacity: Double
    public var respectHighContrastEnabled: Bool

    public static let `default` = KomatiiteBoardShadowPreferencesSnapshot(
        shadowStyle: KomatiiteBoardShadowBounds.defaultShadowStyle,
        blurRadius: KomatiiteBoardShadowBounds.defaultBlurRadius,
        opacity: KomatiiteBoardShadowBounds.defaultOpacity,
        respectHighContrastEnabled: KomatiiteBoardShadowBounds.defaultRespectHighContrastEnabled
    )

    public init(
        shadowStyle: KomatiiteShadowStyle = KomatiiteBoardShadowBounds.defaultShadowStyle,
        blurRadius: Double = KomatiiteBoardShadowBounds.defaultBlurRadius,
        opacity: Double = KomatiiteBoardShadowBounds.defaultOpacity,
        respectHighContrastEnabled: Bool = KomatiiteBoardShadowBounds.defaultRespectHighContrastEnabled
    ) {
        self.shadowStyle = shadowStyle
        self.blurRadius = KomatiiteBoardShadowBounds.clampBlurRadius(blurRadius)
        self.opacity = KomatiiteBoardShadowBounds.clampOpacity(opacity)
        self.respectHighContrastEnabled = respectHighContrastEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case shadowStyle
        case blurRadius
        case opacity
        case respectHighContrastEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedStyle = try container.decode(KomatiiteShadowStyle.self, forKey: .shadowStyle)
        let decodedBlur = try container.decode(Double.self, forKey: .blurRadius)
        let decodedOpacity = try container.decode(Double.self, forKey: .opacity)
        let decodedHighContrast = try container.decode(Bool.self, forKey: .respectHighContrastEnabled)

        guard KomatiiteBoardShadowBounds.isValidBlurRadius(decodedBlur) else {
            throw DecodingError.dataCorruptedError(
                forKey: .blurRadius,
                in: container,
                debugDescription: "blurRadius must be finite and within [0.0, 24.0]."
            )
        }
        guard KomatiiteBoardShadowBounds.isValidOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .opacity,
                in: container,
                debugDescription: "opacity must be finite and within [0.0, 1.0]."
            )
        }

        self.shadowStyle = decodedStyle
        self.blurRadius = decodedBlur == 0.0 ? 0.0 : decodedBlur
        self.opacity = decodedOpacity == 0.0 ? 0.0 : decodedOpacity
        self.respectHighContrastEnabled = decodedHighContrast
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(shadowStyle, forKey: .shadowStyle)
        try container.encode(blurRadius == 0.0 ? 0.0 : blurRadius, forKey: .blurRadius)
        try container.encode(opacity == 0.0 ? 0.0 : opacity, forKey: .opacity)
        try container.encode(respectHighContrastEnabled, forKey: .respectHighContrastEnabled)
    }

    public func effectiveBlurRadius(isHighContrastActive: Bool) -> Double {
        if respectHighContrastEnabled && isHighContrastActive {
            return 0.0
        }
        let baseBlur = KomatiiteBoardShadowBounds.clampBlurRadius(blurRadius)
        let raw = baseBlur * shadowStyle.radiusMultiplier
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(raw, KomatiiteBoardShadowBounds.maxEffectiveBlurRadius)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func effectiveOpacity(ambientLevel: Double) -> Double {
        let baseOpacity = KomatiiteBoardShadowBounds.clampOpacity(opacity)
        let safeAmbient: Double
        if ambientLevel == .infinity {
            safeAmbient = KomatiiteBoardShadowBounds.maxAmbientLevel
        } else if ambientLevel == -.infinity {
            safeAmbient = KomatiiteBoardShadowBounds.minAmbientLevel
        } else if ambientLevel.isFinite {
            safeAmbient = min(max(ambientLevel, KomatiiteBoardShadowBounds.minAmbientLevel), KomatiiteBoardShadowBounds.maxAmbientLevel)
        } else {
            safeAmbient = 0.5
        }
        let raw = baseOpacity * (0.6 + safeAmbient * 0.4)
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(max(raw, KomatiiteBoardShadowBounds.minOpacity), KomatiiteBoardShadowBounds.maxOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum KomatiiteBoardShadowPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved board shadow preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save board shadow preferences: \(reason)"
        }
    }
}

public protocol KomatiiteBoardShadowPreferencesStore: Sendable {
    func load() -> Result<KomatiiteBoardShadowPreferencesSnapshot, KomatiiteBoardShadowPreferencesError>
    func save(_ snapshot: KomatiiteBoardShadowPreferencesSnapshot) -> Result<Void, KomatiiteBoardShadowPreferencesError>
    func clear() -> Result<Void, KomatiiteBoardShadowPreferencesError>
}

public final class UserDefaultsKomatiiteBoardShadowPreferencesStore: KomatiiteBoardShadowPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.komatiiteBoardShadowPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsKomatiiteBoardShadowPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<KomatiiteBoardShadowPreferencesSnapshot, KomatiiteBoardShadowPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(KomatiiteBoardShadowPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: KomatiiteBoardShadowPreferencesSnapshot) -> Result<Void, KomatiiteBoardShadowPreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, KomatiiteBoardShadowPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryKomatiiteBoardShadowPreferencesStore: KomatiiteBoardShadowPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: KomatiiteBoardShadowPreferencesSnapshot?
    private var forcedLoadError: KomatiiteBoardShadowPreferencesError?
    private var forcedSaveError: KomatiiteBoardShadowPreferencesError?

    public init(initialSnapshot: KomatiiteBoardShadowPreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: KomatiiteBoardShadowPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: KomatiiteBoardShadowPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<KomatiiteBoardShadowPreferencesSnapshot, KomatiiteBoardShadowPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: KomatiiteBoardShadowPreferencesSnapshot) -> Result<Void, KomatiiteBoardShadowPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, KomatiiteBoardShadowPreferencesError> {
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
public final class KomatiiteBoardShadowPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: KomatiiteBoardShadowPreferencesSnapshot
    @Published public private(set) var error: KomatiiteBoardShadowPreferencesError?

    private let store: KomatiiteBoardShadowPreferencesStore

    public init(store: KomatiiteBoardShadowPreferencesStore = UserDefaultsKomatiiteBoardShadowPreferencesStore()) {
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

    public func setShadowStyle(_ style: KomatiiteShadowStyle) {
        var next = snapshot
        next.shadowStyle = style
        persist(next)
    }

    public func setBlurRadius(_ radius: Double) {
        var next = snapshot
        next.blurRadius = KomatiiteBoardShadowBounds.clampBlurRadius(radius)
        persist(next)
    }

    public func setOpacity(_ opacity: Double) {
        var next = snapshot
        next.opacity = KomatiiteBoardShadowBounds.clampOpacity(opacity)
        persist(next)
    }

    public func setRespectHighContrastEnabled(_ enabled: Bool) {
        var next = snapshot
        next.respectHighContrastEnabled = enabled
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

    private func persist(_ next: KomatiiteBoardShadowPreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct KomatiiteBoardShadowErrorBannerView: View {
    public let error: KomatiiteBoardShadowPreferencesError
    public let onDismiss: () -> Void

    public init(error: KomatiiteBoardShadowPreferencesError, onDismiss: @escaping () -> Void) {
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

public struct KomatiiteBoardShadowPreferencesCardView: View {
    @ObservedObject public var controller: KomatiiteBoardShadowPreferencesController

    public init(controller: KomatiiteBoardShadowPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Board Shadow")
                .font(.headline)

            if let error = controller.error {
                KomatiiteBoardShadowErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Style",
                selection: Binding(
                    get: { controller.snapshot.shadowStyle },
                    set: { controller.setShadowStyle($0) }
                )
            ) {
                ForEach(KomatiiteShadowStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Blur: %.1f pt", controller.snapshot.blurRadius))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.blurRadius },
                        set: { controller.setBlurRadius($0) }
                    ),
                    in: KomatiiteBoardShadowBounds.minBlurRadius...KomatiiteBoardShadowBounds.maxBlurRadius
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Opacity: \(Int((controller.snapshot.opacity * 100.0).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.opacity },
                        set: { controller.setOpacity($0) }
                    ),
                    in: KomatiiteBoardShadowBounds.minOpacity...KomatiiteBoardShadowBounds.maxOpacity
                )
            }

            Toggle(
                "Respect High Contrast",
                isOn: Binding(
                    get: { controller.snapshot.respectHighContrastEnabled },
                    set: { controller.setRespectHighContrastEnabled($0) }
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
