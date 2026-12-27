import Foundation

public enum AquamarineCelebrationStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case calm
    case sparkle
    case burst

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .calm:
            return "Calm"
        case .sparkle:
            return "Sparkle"
        case .burst:
            return "Burst"
        }
    }

    public var intensityMultiplier: Double {
        switch self {
        case .calm:
            return 0.7
        case .sparkle:
            return 1.0
        case .burst:
            return 1.25
        }
    }
}

public enum AquamarineStageClearBounds {
    public static let minBannerDuration: Double = 0.8
    public static let maxBannerDuration: Double = 6.0
    public static let defaultBannerDuration: Double = 2.4

    public static let minShimmerIntensity: Double = 0.0
    public static let maxShimmerIntensity: Double = 1.0
    public static let defaultShimmerIntensity: Double = 0.75
    public static let maxEffectiveShimmer: Double = 1.0

    public static let minBonusStars: Double = 0.0
    public static let maxBonusStars: Double = 3.0

    public static let defaultCelebrationStyle: AquamarineCelebrationStyle = .sparkle
    public static let defaultAutoAdvanceEnabled: Bool = false

    public static func isValidBannerDuration(_ value: Double) -> Bool {
        value.isFinite && value >= minBannerDuration && value <= maxBannerDuration
    }

    public static func clampBannerDuration(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBannerDuration }
            if value == -.infinity { return minBannerDuration }
            return defaultBannerDuration
        }
        let clamped = min(max(value, minBannerDuration), maxBannerDuration)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidShimmerIntensity(_ value: Double) -> Bool {
        value.isFinite && value >= minShimmerIntensity && value <= maxShimmerIntensity
    }

    public static func clampShimmerIntensity(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxShimmerIntensity }
            if value == -.infinity { return minShimmerIntensity }
            return defaultShimmerIntensity
        }
        let clamped = min(max(value, minShimmerIntensity), maxShimmerIntensity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct AquamarineStageClearPreferencesSnapshot: Codable, Equatable, Sendable {
    public var celebrationStyle: AquamarineCelebrationStyle
    public var bannerDuration: Double
    public var shimmerIntensity: Double
    public var autoAdvanceEnabled: Bool

    public static let `default` = AquamarineStageClearPreferencesSnapshot(
        celebrationStyle: AquamarineStageClearBounds.defaultCelebrationStyle,
        bannerDuration: AquamarineStageClearBounds.defaultBannerDuration,
        shimmerIntensity: AquamarineStageClearBounds.defaultShimmerIntensity,
        autoAdvanceEnabled: AquamarineStageClearBounds.defaultAutoAdvanceEnabled
    )

    public init(
        celebrationStyle: AquamarineCelebrationStyle = AquamarineStageClearBounds.defaultCelebrationStyle,
        bannerDuration: Double = AquamarineStageClearBounds.defaultBannerDuration,
        shimmerIntensity: Double = AquamarineStageClearBounds.defaultShimmerIntensity,
        autoAdvanceEnabled: Bool = AquamarineStageClearBounds.defaultAutoAdvanceEnabled
    ) {
        self.celebrationStyle = celebrationStyle
        self.bannerDuration = AquamarineStageClearBounds.clampBannerDuration(bannerDuration)
        self.shimmerIntensity = AquamarineStageClearBounds.clampShimmerIntensity(shimmerIntensity)
        self.autoAdvanceEnabled = autoAdvanceEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case celebrationStyle
        case bannerDuration
        case shimmerIntensity
        case autoAdvanceEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedStyle = try container.decode(AquamarineCelebrationStyle.self, forKey: .celebrationStyle)
        let decodedDuration = try container.decode(Double.self, forKey: .bannerDuration)
        let decodedShimmer = try container.decode(Double.self, forKey: .shimmerIntensity)
        let decodedAutoAdvance = try container.decode(Bool.self, forKey: .autoAdvanceEnabled)

        guard AquamarineStageClearBounds.isValidBannerDuration(decodedDuration) else {
            throw DecodingError.dataCorruptedError(
                forKey: .bannerDuration,
                in: container,
                debugDescription: "bannerDuration must be finite and within [0.8, 6.0]."
            )
        }
        guard AquamarineStageClearBounds.isValidShimmerIntensity(decodedShimmer) else {
            throw DecodingError.dataCorruptedError(
                forKey: .shimmerIntensity,
                in: container,
                debugDescription: "shimmerIntensity must be finite and within [0.0, 1.0]."
            )
        }

        self.celebrationStyle = decodedStyle
        self.bannerDuration = decodedDuration == 0.0 ? 0.0 : decodedDuration
        self.shimmerIntensity = decodedShimmer == 0.0 ? 0.0 : decodedShimmer
        self.autoAdvanceEnabled = decodedAutoAdvance
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(celebrationStyle, forKey: .celebrationStyle)
        try container.encode(bannerDuration == 0.0 ? 0.0 : bannerDuration, forKey: .bannerDuration)
        try container.encode(shimmerIntensity == 0.0 ? 0.0 : shimmerIntensity, forKey: .shimmerIntensity)
        try container.encode(autoAdvanceEnabled, forKey: .autoAdvanceEnabled)
    }

    public func effectiveShimmer(bonusStars: Double, isReduceMotionActive: Bool) -> Double {
        if isReduceMotionActive {
            return 0.0
        }
        let baseIntensity = AquamarineStageClearBounds.clampShimmerIntensity(shimmerIntensity)
        let safeStars: Double
        if bonusStars == .infinity {
            safeStars = AquamarineStageClearBounds.maxBonusStars
        } else if bonusStars == -.infinity {
            safeStars = AquamarineStageClearBounds.minBonusStars
        } else if bonusStars.isFinite {
            safeStars = min(max(bonusStars, AquamarineStageClearBounds.minBonusStars), AquamarineStageClearBounds.maxBonusStars)
        } else {
            safeStars = 0.0
        }
        let raw = baseIntensity * celebrationStyle.intensityMultiplier * (0.7 + safeStars * 0.1)
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(raw, AquamarineStageClearBounds.maxEffectiveShimmer)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func shouldAutoAdvance(elapsedSeconds: Double) -> Bool {
        guard autoAdvanceEnabled else {
            return false
        }
        if elapsedSeconds == .infinity {
            return true
        }
        guard elapsedSeconds.isFinite else {
            return false
        }
        let safeElapsed = elapsedSeconds == 0.0 ? 0.0 : elapsedSeconds
        return safeElapsed >= AquamarineStageClearBounds.clampBannerDuration(bannerDuration)
    }
}

public enum AquamarineStageClearPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved stage clear preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save stage clear preferences: \(reason)"
        }
    }
}

public protocol AquamarineStageClearPreferencesStore: Sendable {
    func load() -> Result<AquamarineStageClearPreferencesSnapshot, AquamarineStageClearPreferencesError>
    func save(_ snapshot: AquamarineStageClearPreferencesSnapshot) -> Result<Void, AquamarineStageClearPreferencesError>
    func clear() -> Result<Void, AquamarineStageClearPreferencesError>
}

public final class UserDefaultsAquamarineStageClearPreferencesStore: AquamarineStageClearPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.aquamarineStageClearPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsAquamarineStageClearPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<AquamarineStageClearPreferencesSnapshot, AquamarineStageClearPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(AquamarineStageClearPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: AquamarineStageClearPreferencesSnapshot) -> Result<Void, AquamarineStageClearPreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, AquamarineStageClearPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryAquamarineStageClearPreferencesStore: AquamarineStageClearPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: AquamarineStageClearPreferencesSnapshot?
    private var forcedLoadError: AquamarineStageClearPreferencesError?
    private var forcedSaveError: AquamarineStageClearPreferencesError?

    public init(initialSnapshot: AquamarineStageClearPreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: AquamarineStageClearPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: AquamarineStageClearPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<AquamarineStageClearPreferencesSnapshot, AquamarineStageClearPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: AquamarineStageClearPreferencesSnapshot) -> Result<Void, AquamarineStageClearPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, AquamarineStageClearPreferencesError> {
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
public final class AquamarineStageClearPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: AquamarineStageClearPreferencesSnapshot
    @Published public private(set) var error: AquamarineStageClearPreferencesError?

    private let store: AquamarineStageClearPreferencesStore

    public init(store: AquamarineStageClearPreferencesStore = UserDefaultsAquamarineStageClearPreferencesStore()) {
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

    public func setCelebrationStyle(_ style: AquamarineCelebrationStyle) {
        var next = snapshot
        next.celebrationStyle = style
        persist(next)
    }

    public func setBannerDuration(_ duration: Double) {
        var next = snapshot
        next.bannerDuration = AquamarineStageClearBounds.clampBannerDuration(duration)
        persist(next)
    }

    public func setShimmerIntensity(_ intensity: Double) {
        var next = snapshot
        next.shimmerIntensity = AquamarineStageClearBounds.clampShimmerIntensity(intensity)
        persist(next)
    }

    public func setAutoAdvanceEnabled(_ enabled: Bool) {
        var next = snapshot
        next.autoAdvanceEnabled = enabled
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

    private func persist(_ next: AquamarineStageClearPreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct AquamarineStageClearErrorBannerView: View {
    public let error: AquamarineStageClearPreferencesError
    public let onDismiss: () -> Void

    public init(error: AquamarineStageClearPreferencesError, onDismiss: @escaping () -> Void) {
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

public struct AquamarineStageClearPreferencesCardView: View {
    @ObservedObject public var controller: AquamarineStageClearPreferencesController

    public init(controller: AquamarineStageClearPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Stage Clear")
                .font(.headline)

            if let error = controller.error {
                AquamarineStageClearErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Style",
                selection: Binding(
                    get: { controller.snapshot.celebrationStyle },
                    set: { controller.setCelebrationStyle($0) }
                )
            ) {
                ForEach(AquamarineCelebrationStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Duration: %.1fs", controller.snapshot.bannerDuration))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.bannerDuration },
                        set: { controller.setBannerDuration($0) }
                    ),
                    in: AquamarineStageClearBounds.minBannerDuration...AquamarineStageClearBounds.maxBannerDuration
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Shimmer: \(Int((controller.snapshot.shimmerIntensity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.shimmerIntensity },
                        set: { controller.setShimmerIntensity($0) }
                    ),
                    in: AquamarineStageClearBounds.minShimmerIntensity...AquamarineStageClearBounds.maxShimmerIntensity
                )
            }

            Toggle(
                "Auto-Advance",
                isOn: Binding(
                    get: { controller.snapshot.autoAdvanceEnabled },
                    set: { controller.setAutoAdvanceEnabled($0) }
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
