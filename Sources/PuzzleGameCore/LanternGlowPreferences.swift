import Foundation

public enum LanternGlowBounds {
    public static let minMaxDimPercent: Int = 10
    public static let maxMaxDimPercent: Int = 70
    public static let defaultMaxDimPercent: Int = 35

    public static let minRampMinutes: Int = 5
    public static let maxRampMinutes: Int = 60
    public static let defaultRampMinutes: Int = 20

    public static func isValidMaxDimPercent(_ value: Int) -> Bool {
        value >= minMaxDimPercent && value <= maxMaxDimPercent
    }

    public static func clampMaxDimPercent(_ value: Int) -> Int {
        Swift.min(maxMaxDimPercent, Swift.max(minMaxDimPercent, value))
    }

    public static func isValidRampMinutes(_ value: Int) -> Bool {
        value >= minRampMinutes && value <= maxRampMinutes
    }

    public static func clampRampMinutes(_ value: Int) -> Int {
        Swift.min(maxRampMinutes, Swift.max(minRampMinutes, value))
    }
}

public enum LanternGlowWarmth: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case soft
    case amber
    case candle

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .soft:
            return "Soft Dusk"
        case .amber:
            return "Warm Amber"
        case .candle:
            return "Candlelight"
        }
    }

    public var tintStrength: Double {
        switch self {
        case .soft:
            return 0.25
        case .amber:
            return 0.55
        case .candle:
            return 0.85
        }
    }
}

public struct LanternGlowPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let warmth: LanternGlowWarmth
    public let maxDimPercent: Int
    public let rampMinutes: Int
    public let preserveTileContrast: Bool

    public init(
        isEnabled: Bool = false,
        warmth: LanternGlowWarmth = .amber,
        maxDimPercent: Int = LanternGlowBounds.defaultMaxDimPercent,
        rampMinutes: Int = LanternGlowBounds.defaultRampMinutes,
        preserveTileContrast: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.warmth = warmth
        self.maxDimPercent = LanternGlowBounds.clampMaxDimPercent(maxDimPercent)
        self.rampMinutes = LanternGlowBounds.clampRampMinutes(rampMinutes)
        self.preserveTileContrast = preserveTileContrast
    }

    public static let `default` = LanternGlowPreferencesSnapshot()

    public func dimFraction(elapsedMinutes: Double) -> Double {
        guard isEnabled, elapsedMinutes.isFinite, elapsedMinutes > 0 else {
            return 0
        }
        let ramp = Double(rampMinutes)
        let cap = Double(maxDimPercent) / 100.0
        guard ramp.isFinite, ramp > 0, cap.isFinite, cap > 0 else {
            return 0
        }
        let effectiveCap = preserveTileContrast ? Swift.min(cap, 0.55) : cap
        let progress = Swift.min(1.0, Swift.max(0.0, elapsedMinutes / ramp))
        let result = progress * effectiveCap
        guard result.isFinite else {
            return 0
        }
        return abs(result) < 1e-12 ? 0 : result
    }

    public func validated() -> LanternGlowPreferencesSnapshot {
        LanternGlowPreferencesSnapshot(
            isEnabled: isEnabled,
            warmth: warmth,
            maxDimPercent: maxDimPercent,
            rampMinutes: rampMinutes,
            preserveTileContrast: preserveTileContrast
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case warmth
        case maxDimPercent
        case rampMinutes
        case preserveTileContrast
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let warmth = try container.decode(LanternGlowWarmth.self, forKey: .warmth)
        let maxDimPercent = try container.decode(Int.self, forKey: .maxDimPercent)
        let rampMinutes = try container.decode(Int.self, forKey: .rampMinutes)
        let preserveTileContrast = try container.decode(Bool.self, forKey: .preserveTileContrast)

        guard LanternGlowBounds.isValidMaxDimPercent(maxDimPercent) else {
            throw DecodingError.dataCorruptedError(forKey: .maxDimPercent, in: container, debugDescription: "maxDimPercent out of range")
        }
        guard LanternGlowBounds.isValidRampMinutes(rampMinutes) else {
            throw DecodingError.dataCorruptedError(forKey: .rampMinutes, in: container, debugDescription: "rampMinutes out of range")
        }

        self.isEnabled = isEnabled
        self.warmth = warmth
        self.maxDimPercent = maxDimPercent
        self.rampMinutes = rampMinutes
        self.preserveTileContrast = preserveTileContrast
    }
}

public enum LanternGlowPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved lantern glow preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save lantern glow preferences: \(reason)"
        }
    }
}

public protocol LanternGlowPreferencesStore: AnyObject {
    func load() -> Result<LanternGlowPreferencesSnapshot?, LanternGlowPreferencesError>
    func save(_ snapshot: LanternGlowPreferencesSnapshot) -> Result<Void, LanternGlowPreferencesError>
    func clear() -> Result<Void, LanternGlowPreferencesError>
}

public final class InMemoryLanternGlowPreferencesStore: LanternGlowPreferencesStore {
    private var stored: LanternGlowPreferencesSnapshot?
    public var nextLoadError: LanternGlowPreferencesError?
    public var nextSaveError: LanternGlowPreferencesError?
    public var nextClearError: LanternGlowPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: LanternGlowPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<LanternGlowPreferencesSnapshot?, LanternGlowPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: LanternGlowPreferencesSnapshot) -> Result<Void, LanternGlowPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, LanternGlowPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsLanternGlowPreferencesStore: LanternGlowPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.lanternGlowPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsLanternGlowPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<LanternGlowPreferencesSnapshot?, LanternGlowPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(LanternGlowPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: LanternGlowPreferencesSnapshot) -> Result<Void, LanternGlowPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, LanternGlowPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class LanternGlowPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: LanternGlowPreferencesSnapshot
    @Published public private(set) var error: LanternGlowPreferencesError?

    private let store: LanternGlowPreferencesStore

    public init(store: LanternGlowPreferencesStore = UserDefaultsLanternGlowPreferencesStore()) {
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
        apply(LanternGlowPreferencesSnapshot(
            isEnabled: value,
            warmth: snapshot.warmth,
            maxDimPercent: snapshot.maxDimPercent,
            rampMinutes: snapshot.rampMinutes,
            preserveTileContrast: snapshot.preserveTileContrast
        ))
    }

    @discardableResult
    public func setWarmth(_ value: LanternGlowWarmth) -> Bool {
        apply(LanternGlowPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            warmth: value,
            maxDimPercent: snapshot.maxDimPercent,
            rampMinutes: snapshot.rampMinutes,
            preserveTileContrast: snapshot.preserveTileContrast
        ))
    }

    @discardableResult
    public func setMaxDimPercent(_ value: Int) -> Bool {
        apply(LanternGlowPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            warmth: snapshot.warmth,
            maxDimPercent: value,
            rampMinutes: snapshot.rampMinutes,
            preserveTileContrast: snapshot.preserveTileContrast
        ))
    }

    @discardableResult
    public func setRampMinutes(_ value: Int) -> Bool {
        apply(LanternGlowPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            warmth: snapshot.warmth,
            maxDimPercent: snapshot.maxDimPercent,
            rampMinutes: value,
            preserveTileContrast: snapshot.preserveTileContrast
        ))
    }

    @discardableResult
    public func setPreserveTileContrast(_ value: Bool) -> Bool {
        apply(LanternGlowPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            warmth: snapshot.warmth,
            maxDimPercent: snapshot.maxDimPercent,
            rampMinutes: snapshot.rampMinutes,
            preserveTileContrast: value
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

    private func apply(_ candidate: LanternGlowPreferencesSnapshot) -> Bool {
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

public struct LanternGlowPreferencesErrorBannerView: View {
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

public struct LanternGlowPreferencesCardView: View {
    @ObservedObject private var controller: LanternGlowPreferencesController

    public init(controller: LanternGlowPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Lantern Glow")
                .font(.headline)

            if let error = controller.error {
                LanternGlowPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Enable Lantern Glow",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Warmth Tone",
                selection: Binding(
                    get: { controller.snapshot.warmth },
                    set: { controller.setWarmth($0) }
                )
            ) {
                ForEach(LanternGlowWarmth.allCases) { warmth in
                    Text(warmth.displayName).tag(warmth)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.maxDimPercent },
                    set: { controller.setMaxDimPercent($0) }
                ),
                in: LanternGlowBounds.minMaxDimPercent...LanternGlowBounds.maxMaxDimPercent,
                step: 5
            ) {
                Text("Max Dimming: \(controller.snapshot.maxDimPercent)%")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.rampMinutes },
                    set: { controller.setRampMinutes($0) }
                ),
                in: LanternGlowBounds.minRampMinutes...LanternGlowBounds.maxRampMinutes,
                step: 5
            ) {
                Text("Ramp Duration: \(controller.snapshot.rampMinutes) min")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Preserve Tile Contrast",
                isOn: Binding(
                    get: { controller.snapshot.preserveTileContrast },
                    set: { controller.setPreserveTileContrast($0) }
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
