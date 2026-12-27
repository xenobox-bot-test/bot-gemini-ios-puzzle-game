import Foundation

public enum GarnetMeterStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case segmented
    case smooth
    case arc

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .segmented:
            return "Segmented"
        case .smooth:
            return "Smooth"
        case .arc:
            return "Arc"
        }
    }

    public var fillMultiplier: Double {
        switch self {
        case .segmented:
            return 1.0
        case .smooth:
            return 1.05
        case .arc:
            return 1.12
        }
    }
}

public enum GarnetComboMeterBounds {
    public static let minFillSpeed: Double = 0.5
    public static let maxFillSpeed: Double = 2.0
    public static let defaultFillSpeed: Double = 1.0
    public static let maxEffectiveFillRate: Double = 2.5

    public static let minDecayDelay: Double = 0.5
    public static let maxDecayDelay: Double = 6.0
    public static let defaultDecayDelay: Double = 2.5

    public static let minComboLevel: Double = 0.0
    public static let maxComboLevel: Double = 50.0
    public static let boostComboThreshold: Double = 10.0

    public static let defaultMeterStyle: GarnetMeterStyle = .segmented
    public static let defaultGlowOnMaxEnabled: Bool = true

    public static func isValidFillSpeed(_ value: Double) -> Bool {
        value.isFinite && value >= minFillSpeed && value <= maxFillSpeed
    }

    public static func clampFillSpeed(_ value: Double) -> Double {
        guard value.isFinite else { return defaultFillSpeed }
        let clamped = min(max(value, minFillSpeed), maxFillSpeed)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidDecayDelay(_ value: Double) -> Bool {
        value.isFinite && value >= minDecayDelay && value <= maxDecayDelay
    }

    public static func clampDecayDelay(_ value: Double) -> Double {
        guard value.isFinite else { return defaultDecayDelay }
        let clamped = min(max(value, minDecayDelay), maxDecayDelay)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct GarnetComboMeterPreferencesSnapshot: Codable, Equatable, Sendable {
    public var meterStyle: GarnetMeterStyle
    public var fillSpeed: Double
    public var decayDelay: Double
    public var glowOnMaxEnabled: Bool

    public static let `default` = GarnetComboMeterPreferencesSnapshot(
        meterStyle: GarnetComboMeterBounds.defaultMeterStyle,
        fillSpeed: GarnetComboMeterBounds.defaultFillSpeed,
        decayDelay: GarnetComboMeterBounds.defaultDecayDelay,
        glowOnMaxEnabled: GarnetComboMeterBounds.defaultGlowOnMaxEnabled
    )

    public init(
        meterStyle: GarnetMeterStyle = GarnetComboMeterBounds.defaultMeterStyle,
        fillSpeed: Double = GarnetComboMeterBounds.defaultFillSpeed,
        decayDelay: Double = GarnetComboMeterBounds.defaultDecayDelay,
        glowOnMaxEnabled: Bool = GarnetComboMeterBounds.defaultGlowOnMaxEnabled
    ) {
        self.meterStyle = meterStyle
        self.fillSpeed = GarnetComboMeterBounds.clampFillSpeed(fillSpeed)
        self.decayDelay = GarnetComboMeterBounds.clampDecayDelay(decayDelay)
        self.glowOnMaxEnabled = glowOnMaxEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case meterStyle
        case fillSpeed
        case decayDelay
        case glowOnMaxEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedStyle = try container.decode(GarnetMeterStyle.self, forKey: .meterStyle)
        let decodedSpeed = try container.decode(Double.self, forKey: .fillSpeed)
        let decodedDelay = try container.decode(Double.self, forKey: .decayDelay)
        let decodedGlow = try container.decode(Bool.self, forKey: .glowOnMaxEnabled)

        guard GarnetComboMeterBounds.isValidFillSpeed(decodedSpeed) else {
            throw DecodingError.dataCorruptedError(
                forKey: .fillSpeed,
                in: container,
                debugDescription: "fillSpeed must be finite and within [0.5, 2.0]."
            )
        }
        guard GarnetComboMeterBounds.isValidDecayDelay(decodedDelay) else {
            throw DecodingError.dataCorruptedError(
                forKey: .decayDelay,
                in: container,
                debugDescription: "decayDelay must be finite and within [0.5, 6.0]."
            )
        }

        self.meterStyle = decodedStyle
        self.fillSpeed = decodedSpeed == 0.0 ? 0.0 : decodedSpeed
        self.decayDelay = decodedDelay == 0.0 ? 0.0 : decodedDelay
        self.glowOnMaxEnabled = decodedGlow
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(meterStyle, forKey: .meterStyle)
        try container.encode(fillSpeed == 0.0 ? 0.0 : fillSpeed, forKey: .fillSpeed)
        try container.encode(decayDelay == 0.0 ? 0.0 : decayDelay, forKey: .decayDelay)
        try container.encode(glowOnMaxEnabled, forKey: .glowOnMaxEnabled)
    }

    public func effectiveFillRate(comboLevel: Double) -> Double {
        let baseSpeed = GarnetComboMeterBounds.clampFillSpeed(fillSpeed)
        let safeLevel: Double
        if comboLevel == .infinity {
            safeLevel = GarnetComboMeterBounds.maxComboLevel
        } else if comboLevel == -.infinity {
            safeLevel = GarnetComboMeterBounds.minComboLevel
        } else if comboLevel.isFinite {
            safeLevel = min(max(comboLevel, GarnetComboMeterBounds.minComboLevel), GarnetComboMeterBounds.maxComboLevel)
        } else {
            safeLevel = 0.0
        }
        let levelBoost = safeLevel >= GarnetComboMeterBounds.boostComboThreshold ? 1.15 : 1.0
        let raw = baseSpeed * meterStyle.fillMultiplier * levelBoost
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(raw, GarnetComboMeterBounds.maxEffectiveFillRate)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func shouldGlow(comboLevel: Double, isReduceMotionActive: Bool) -> Bool {
        guard glowOnMaxEnabled, !isReduceMotionActive else {
            return false
        }
        if comboLevel == .infinity {
            return true
        }
        guard comboLevel.isFinite else {
            return false
        }
        let safeLevel = comboLevel == 0.0 ? 0.0 : comboLevel
        return safeLevel >= GarnetComboMeterBounds.maxComboLevel
    }
}

public enum GarnetComboMeterPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved combo meter preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save combo meter preferences: \(reason)"
        }
    }
}

public protocol GarnetComboMeterPreferencesStore: Sendable {
    func load() -> Result<GarnetComboMeterPreferencesSnapshot, GarnetComboMeterPreferencesError>
    func save(_ snapshot: GarnetComboMeterPreferencesSnapshot) -> Result<Void, GarnetComboMeterPreferencesError>
    func clear() -> Result<Void, GarnetComboMeterPreferencesError>
}

public final class UserDefaultsGarnetComboMeterPreferencesStore: GarnetComboMeterPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.garnetComboMeterPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsGarnetComboMeterPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<GarnetComboMeterPreferencesSnapshot, GarnetComboMeterPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(GarnetComboMeterPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: GarnetComboMeterPreferencesSnapshot) -> Result<Void, GarnetComboMeterPreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, GarnetComboMeterPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryGarnetComboMeterPreferencesStore: GarnetComboMeterPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: GarnetComboMeterPreferencesSnapshot?
    private var forcedLoadError: GarnetComboMeterPreferencesError?
    private var forcedSaveError: GarnetComboMeterPreferencesError?

    public init(initialSnapshot: GarnetComboMeterPreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: GarnetComboMeterPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: GarnetComboMeterPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<GarnetComboMeterPreferencesSnapshot, GarnetComboMeterPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: GarnetComboMeterPreferencesSnapshot) -> Result<Void, GarnetComboMeterPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, GarnetComboMeterPreferencesError> {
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
public final class GarnetComboMeterPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: GarnetComboMeterPreferencesSnapshot
    @Published public private(set) var error: GarnetComboMeterPreferencesError?

    private let store: GarnetComboMeterPreferencesStore

    public init(store: GarnetComboMeterPreferencesStore = UserDefaultsGarnetComboMeterPreferencesStore()) {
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

    public func setMeterStyle(_ style: GarnetMeterStyle) {
        var next = snapshot
        next.meterStyle = style
        persist(next)
    }

    public func setFillSpeed(_ speed: Double) {
        var next = snapshot
        next.fillSpeed = GarnetComboMeterBounds.clampFillSpeed(speed)
        persist(next)
    }

    public func setDecayDelay(_ delay: Double) {
        var next = snapshot
        next.decayDelay = GarnetComboMeterBounds.clampDecayDelay(delay)
        persist(next)
    }

    public func setGlowOnMaxEnabled(_ enabled: Bool) {
        var next = snapshot
        next.glowOnMaxEnabled = enabled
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

    private func persist(_ next: GarnetComboMeterPreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct GarnetComboMeterErrorBannerView: View {
    public let error: GarnetComboMeterPreferencesError
    public let onDismiss: () -> Void

    public init(error: GarnetComboMeterPreferencesError, onDismiss: @escaping () -> Void) {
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

public struct GarnetComboMeterPreferencesCardView: View {
    @ObservedObject public var controller: GarnetComboMeterPreferencesController

    public init(controller: GarnetComboMeterPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Combo Meter")
                .font(.headline)

            if let error = controller.error {
                GarnetComboMeterErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Style",
                selection: Binding(
                    get: { controller.snapshot.meterStyle },
                    set: { controller.setMeterStyle($0) }
                )
            ) {
                ForEach(GarnetMeterStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Fill Speed: %.2fx", controller.snapshot.fillSpeed))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.fillSpeed },
                        set: { controller.setFillSpeed($0) }
                    ),
                    in: GarnetComboMeterBounds.minFillSpeed...GarnetComboMeterBounds.maxFillSpeed
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Decay Delay: %.1fs", controller.snapshot.decayDelay))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.decayDelay },
                        set: { controller.setDecayDelay($0) }
                    ),
                    in: GarnetComboMeterBounds.minDecayDelay...GarnetComboMeterBounds.maxDecayDelay
                )
            }

            Toggle(
                "Glow on Max Combo",
                isOn: Binding(
                    get: { controller.snapshot.glowOnMaxEnabled },
                    set: { controller.setGlowOnMaxEnabled($0) }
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
