import Foundation

public enum AmethystBannerStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case compact
    case ribbon
    case pill

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .compact:
            return "Compact"
        case .ribbon:
            return "Ribbon"
        case .pill:
            return "Pill"
        }
    }

    public var scaleMultiplier: Double {
        switch self {
        case .compact:
            return 0.9
        case .ribbon:
            return 1.1
        case .pill:
            return 1.0
        }
    }
}

public enum AmethystTurnBannerBounds {
    public static let minDisplayDuration: Double = 0.5
    public static let maxDisplayDuration: Double = 5.0
    public static let defaultDisplayDuration: Double = 1.8

    public static let minBannerScale: Double = 0.8
    public static let maxBannerScale: Double = 1.4
    public static let defaultBannerScale: Double = 1.0
    public static let maxEffectiveScale: Double = 1.6

    public static let minComboBonus: Double = 0.0
    public static let maxComboBonus: Double = 10.0

    public static let defaultBannerStyle: AmethystBannerStyle = .pill
    public static let defaultAutoDismissEnabled: Bool = true

    public static func isValidDisplayDuration(_ value: Double) -> Bool {
        value.isFinite && value >= minDisplayDuration && value <= maxDisplayDuration
    }

    public static func clampDisplayDuration(_ value: Double) -> Double {
        guard value.isFinite else { return defaultDisplayDuration }
        let clamped = min(max(value, minDisplayDuration), maxDisplayDuration)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidBannerScale(_ value: Double) -> Bool {
        value.isFinite && value >= minBannerScale && value <= maxBannerScale
    }

    public static func clampBannerScale(_ value: Double) -> Double {
        guard value.isFinite else { return defaultBannerScale }
        let clamped = min(max(value, minBannerScale), maxBannerScale)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct AmethystTurnBannerPreferencesSnapshot: Codable, Equatable, Sendable {
    public var bannerStyle: AmethystBannerStyle
    public var displayDuration: Double
    public var bannerScale: Double
    public var autoDismissEnabled: Bool

    public static let `default` = AmethystTurnBannerPreferencesSnapshot(
        bannerStyle: AmethystTurnBannerBounds.defaultBannerStyle,
        displayDuration: AmethystTurnBannerBounds.defaultDisplayDuration,
        bannerScale: AmethystTurnBannerBounds.defaultBannerScale,
        autoDismissEnabled: AmethystTurnBannerBounds.defaultAutoDismissEnabled
    )

    public init(
        bannerStyle: AmethystBannerStyle = AmethystTurnBannerBounds.defaultBannerStyle,
        displayDuration: Double = AmethystTurnBannerBounds.defaultDisplayDuration,
        bannerScale: Double = AmethystTurnBannerBounds.defaultBannerScale,
        autoDismissEnabled: Bool = AmethystTurnBannerBounds.defaultAutoDismissEnabled
    ) {
        self.bannerStyle = bannerStyle
        self.displayDuration = AmethystTurnBannerBounds.clampDisplayDuration(displayDuration)
        self.bannerScale = AmethystTurnBannerBounds.clampBannerScale(bannerScale)
        self.autoDismissEnabled = autoDismissEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case bannerStyle
        case displayDuration
        case bannerScale
        case autoDismissEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedStyle = try container.decode(AmethystBannerStyle.self, forKey: .bannerStyle)
        let decodedDuration = try container.decode(Double.self, forKey: .displayDuration)
        let decodedScale = try container.decode(Double.self, forKey: .bannerScale)
        let decodedAutoDismiss = try container.decode(Bool.self, forKey: .autoDismissEnabled)

        guard AmethystTurnBannerBounds.isValidDisplayDuration(decodedDuration) else {
            throw DecodingError.dataCorruptedError(
                forKey: .displayDuration,
                in: container,
                debugDescription: "displayDuration must be finite and within [0.5, 5.0]."
            )
        }
        guard AmethystTurnBannerBounds.isValidBannerScale(decodedScale) else {
            throw DecodingError.dataCorruptedError(
                forKey: .bannerScale,
                in: container,
                debugDescription: "bannerScale must be finite and within [0.8, 1.4]."
            )
        }

        self.bannerStyle = decodedStyle
        self.displayDuration = decodedDuration == 0.0 ? 0.0 : decodedDuration
        self.bannerScale = decodedScale == 0.0 ? 0.0 : decodedScale
        self.autoDismissEnabled = decodedAutoDismiss
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(bannerStyle, forKey: .bannerStyle)
        try container.encode(displayDuration == 0.0 ? 0.0 : displayDuration, forKey: .displayDuration)
        try container.encode(bannerScale == 0.0 ? 0.0 : bannerScale, forKey: .bannerScale)
        try container.encode(autoDismissEnabled, forKey: .autoDismissEnabled)
    }

    public func effectiveBannerScale(comboBonus: Double, isCompactWidth: Bool) -> Double {
        let baseScale = AmethystTurnBannerBounds.clampBannerScale(bannerScale)
        let safeBonus: Double
        if comboBonus == .infinity {
            safeBonus = AmethystTurnBannerBounds.maxComboBonus
        } else if comboBonus == -.infinity {
            safeBonus = AmethystTurnBannerBounds.minComboBonus
        } else if comboBonus.isFinite {
            safeBonus = min(max(comboBonus, AmethystTurnBannerBounds.minComboBonus), AmethystTurnBannerBounds.maxComboBonus)
        } else {
            safeBonus = 0.0
        }
        let compactFactor = isCompactWidth ? 0.9 : 1.0
        let raw = baseScale * bannerStyle.scaleMultiplier * (1.0 + safeBonus * 0.02) * compactFactor
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(raw, AmethystTurnBannerBounds.maxEffectiveScale)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func shouldAutoDismiss(elapsedSeconds: Double) -> Bool {
        guard autoDismissEnabled else {
            return false
        }
        if elapsedSeconds == .infinity {
            return true
        }
        guard elapsedSeconds.isFinite else {
            return false
        }
        let safeElapsed = elapsedSeconds == 0.0 ? 0.0 : elapsedSeconds
        return safeElapsed >= AmethystTurnBannerBounds.clampDisplayDuration(displayDuration)
    }
}

public enum AmethystTurnBannerPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved turn banner preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save turn banner preferences: \(reason)"
        }
    }
}

public protocol AmethystTurnBannerPreferencesStore: Sendable {
    func load() -> Result<AmethystTurnBannerPreferencesSnapshot, AmethystTurnBannerPreferencesError>
    func save(_ snapshot: AmethystTurnBannerPreferencesSnapshot) -> Result<Void, AmethystTurnBannerPreferencesError>
    func clear() -> Result<Void, AmethystTurnBannerPreferencesError>
}

public final class UserDefaultsAmethystTurnBannerPreferencesStore: AmethystTurnBannerPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.amethystTurnBannerPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsAmethystTurnBannerPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<AmethystTurnBannerPreferencesSnapshot, AmethystTurnBannerPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(AmethystTurnBannerPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: AmethystTurnBannerPreferencesSnapshot) -> Result<Void, AmethystTurnBannerPreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, AmethystTurnBannerPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryAmethystTurnBannerPreferencesStore: AmethystTurnBannerPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: AmethystTurnBannerPreferencesSnapshot?
    private var forcedLoadError: AmethystTurnBannerPreferencesError?
    private var forcedSaveError: AmethystTurnBannerPreferencesError?

    public init(initialSnapshot: AmethystTurnBannerPreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: AmethystTurnBannerPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: AmethystTurnBannerPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<AmethystTurnBannerPreferencesSnapshot, AmethystTurnBannerPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: AmethystTurnBannerPreferencesSnapshot) -> Result<Void, AmethystTurnBannerPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, AmethystTurnBannerPreferencesError> {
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
public final class AmethystTurnBannerPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: AmethystTurnBannerPreferencesSnapshot
    @Published public private(set) var error: AmethystTurnBannerPreferencesError?

    private let store: AmethystTurnBannerPreferencesStore

    public init(store: AmethystTurnBannerPreferencesStore = UserDefaultsAmethystTurnBannerPreferencesStore()) {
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

    public func setBannerStyle(_ style: AmethystBannerStyle) {
        var next = snapshot
        next.bannerStyle = style
        persist(next)
    }

    public func setDisplayDuration(_ duration: Double) {
        var next = snapshot
        next.displayDuration = AmethystTurnBannerBounds.clampDisplayDuration(duration)
        persist(next)
    }

    public func setBannerScale(_ scale: Double) {
        var next = snapshot
        next.bannerScale = AmethystTurnBannerBounds.clampBannerScale(scale)
        persist(next)
    }

    public func setAutoDismissEnabled(_ enabled: Bool) {
        var next = snapshot
        next.autoDismissEnabled = enabled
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

    private func persist(_ next: AmethystTurnBannerPreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct AmethystTurnBannerErrorBannerView: View {
    public let error: AmethystTurnBannerPreferencesError
    public let onDismiss: () -> Void

    public init(error: AmethystTurnBannerPreferencesError, onDismiss: @escaping () -> Void) {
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

public struct AmethystTurnBannerPreferencesCardView: View {
    @ObservedObject public var controller: AmethystTurnBannerPreferencesController

    public init(controller: AmethystTurnBannerPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Turn Banner")
                .font(.headline)

            if let error = controller.error {
                AmethystTurnBannerErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Style",
                selection: Binding(
                    get: { controller.snapshot.bannerStyle },
                    set: { controller.setBannerStyle($0) }
                )
            ) {
                ForEach(AmethystBannerStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Duration: %.1fs", controller.snapshot.displayDuration))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.displayDuration },
                        set: { controller.setDisplayDuration($0) }
                    ),
                    in: AmethystTurnBannerBounds.minDisplayDuration...AmethystTurnBannerBounds.maxDisplayDuration
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Scale: %.2fx", controller.snapshot.bannerScale))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.bannerScale },
                        set: { controller.setBannerScale($0) }
                    ),
                    in: AmethystTurnBannerBounds.minBannerScale...AmethystTurnBannerBounds.maxBannerScale
                )
            }

            Toggle(
                "Auto-Dismiss",
                isOn: Binding(
                    get: { controller.snapshot.autoDismissEnabled },
                    set: { controller.setAutoDismissEnabled($0) }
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
