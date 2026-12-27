import Foundation

public enum EmberSparkBounds {
    public static let minParticleCount: Int = 4
    public static let maxParticleCount: Int = 36
    public static let defaultParticleCount: Int = 14

    public static let minDriftHeightPoints: Int = 16
    public static let maxDriftHeightPoints: Int = 96
    public static let defaultDriftHeightPoints: Int = 48

    public static func isValidParticleCount(_ value: Int) -> Bool {
        value >= minParticleCount && value <= maxParticleCount
    }

    public static func clampParticleCount(_ value: Int) -> Int {
        Swift.min(maxParticleCount, Swift.max(minParticleCount, value))
    }

    public static func isValidDriftHeightPoints(_ value: Int) -> Bool {
        value >= minDriftHeightPoints && value <= maxDriftHeightPoints
    }

    public static func clampDriftHeightPoints(_ value: Int) -> Int {
        Swift.min(maxDriftHeightPoints, Swift.max(minDriftHeightPoints, value))
    }
}

public enum EmberSparkPalette: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case gold
    case copper
    case violet

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .gold:
            return "Warm Gold"
        case .copper:
            return "Copper Glow"
        case .violet:
            return "Twilight Violet"
        }
    }
}

public struct EmberSparkSample: Equatable, Sendable {
    public let verticalOffsetPoints: Double
    public let opacity: Double

    public init(verticalOffsetPoints: Double, opacity: Double) {
        self.verticalOffsetPoints = verticalOffsetPoints
        self.opacity = opacity
    }
}

public struct EmberSparkPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let palette: EmberSparkPalette
    public let particleCount: Int
    public let driftHeightPoints: Int
    public let comboOnly: Bool

    public init(
        isEnabled: Bool = true,
        palette: EmberSparkPalette = .gold,
        particleCount: Int = EmberSparkBounds.defaultParticleCount,
        driftHeightPoints: Int = EmberSparkBounds.defaultDriftHeightPoints,
        comboOnly: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.palette = palette
        self.particleCount = EmberSparkBounds.clampParticleCount(particleCount)
        self.driftHeightPoints = EmberSparkBounds.clampDriftHeightPoints(driftHeightPoints)
        self.comboOnly = comboOnly
    }

    public static let `default` = EmberSparkPreferencesSnapshot()

    public func effectiveParticleCount(comboCount: Int) -> Int {
        guard isEnabled else {
            return 0
        }
        if comboOnly && comboCount < 2 {
            return 0
        }
        let bonus = comboCount >= 4 ? 4 : 0
        return EmberSparkBounds.clampParticleCount(particleCount + bonus)
    }

    public func sparkSample(normalizedProgress: Double) -> EmberSparkSample? {
        guard isEnabled, normalizedProgress.isFinite, normalizedProgress >= 0, normalizedProgress <= 1 else {
            return nil
        }
        let offset = normalizedProgress * Double(driftHeightPoints)
        let opacity = 1.0 - normalizedProgress * normalizedProgress
        guard offset.isFinite, opacity.isFinite else {
            return nil
        }
        return EmberSparkSample(
            verticalOffsetPoints: abs(offset) < 1e-12 ? 0 : offset,
            opacity: abs(opacity) < 1e-12 ? 0 : Swift.min(1, Swift.max(0, opacity))
        )
    }

    public func validated() -> EmberSparkPreferencesSnapshot {
        EmberSparkPreferencesSnapshot(
            isEnabled: isEnabled,
            palette: palette,
            particleCount: particleCount,
            driftHeightPoints: driftHeightPoints,
            comboOnly: comboOnly
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case palette
        case particleCount
        case driftHeightPoints
        case comboOnly
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let palette = try container.decode(EmberSparkPalette.self, forKey: .palette)
        let particleCount = try container.decode(Int.self, forKey: .particleCount)
        let driftHeightPoints = try container.decode(Int.self, forKey: .driftHeightPoints)
        let comboOnly = try container.decode(Bool.self, forKey: .comboOnly)

        guard EmberSparkBounds.isValidParticleCount(particleCount) else {
            throw DecodingError.dataCorruptedError(forKey: .particleCount, in: container, debugDescription: "particleCount out of range")
        }
        guard EmberSparkBounds.isValidDriftHeightPoints(driftHeightPoints) else {
            throw DecodingError.dataCorruptedError(forKey: .driftHeightPoints, in: container, debugDescription: "driftHeightPoints out of range")
        }

        self.isEnabled = isEnabled
        self.palette = palette
        self.particleCount = particleCount
        self.driftHeightPoints = driftHeightPoints
        self.comboOnly = comboOnly
    }
}

public enum EmberSparkPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved ember spark preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save ember spark preferences: \(reason)"
        }
    }
}

public protocol EmberSparkPreferencesStore: AnyObject {
    func load() -> Result<EmberSparkPreferencesSnapshot?, EmberSparkPreferencesError>
    func save(_ snapshot: EmberSparkPreferencesSnapshot) -> Result<Void, EmberSparkPreferencesError>
    func clear() -> Result<Void, EmberSparkPreferencesError>
}

public final class InMemoryEmberSparkPreferencesStore: EmberSparkPreferencesStore {
    private var stored: EmberSparkPreferencesSnapshot?
    public var nextLoadError: EmberSparkPreferencesError?
    public var nextSaveError: EmberSparkPreferencesError?
    public var nextClearError: EmberSparkPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: EmberSparkPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<EmberSparkPreferencesSnapshot?, EmberSparkPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: EmberSparkPreferencesSnapshot) -> Result<Void, EmberSparkPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, EmberSparkPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsEmberSparkPreferencesStore: EmberSparkPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.emberSparkPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsEmberSparkPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<EmberSparkPreferencesSnapshot?, EmberSparkPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(EmberSparkPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: EmberSparkPreferencesSnapshot) -> Result<Void, EmberSparkPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, EmberSparkPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class EmberSparkPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: EmberSparkPreferencesSnapshot
    @Published public private(set) var error: EmberSparkPreferencesError?

    private let store: EmberSparkPreferencesStore

    public init(store: EmberSparkPreferencesStore = UserDefaultsEmberSparkPreferencesStore()) {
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
        apply(EmberSparkPreferencesSnapshot(
            isEnabled: value,
            palette: snapshot.palette,
            particleCount: snapshot.particleCount,
            driftHeightPoints: snapshot.driftHeightPoints,
            comboOnly: snapshot.comboOnly
        ))
    }

    @discardableResult
    public func setPalette(_ value: EmberSparkPalette) -> Bool {
        apply(EmberSparkPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            palette: value,
            particleCount: snapshot.particleCount,
            driftHeightPoints: snapshot.driftHeightPoints,
            comboOnly: snapshot.comboOnly
        ))
    }

    @discardableResult
    public func setParticleCount(_ value: Int) -> Bool {
        apply(EmberSparkPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            palette: snapshot.palette,
            particleCount: value,
            driftHeightPoints: snapshot.driftHeightPoints,
            comboOnly: snapshot.comboOnly
        ))
    }

    @discardableResult
    public func setDriftHeightPoints(_ value: Int) -> Bool {
        apply(EmberSparkPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            palette: snapshot.palette,
            particleCount: snapshot.particleCount,
            driftHeightPoints: value,
            comboOnly: snapshot.comboOnly
        ))
    }

    @discardableResult
    public func setComboOnly(_ value: Bool) -> Bool {
        apply(EmberSparkPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            palette: snapshot.palette,
            particleCount: snapshot.particleCount,
            driftHeightPoints: snapshot.driftHeightPoints,
            comboOnly: value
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

    private func apply(_ candidate: EmberSparkPreferencesSnapshot) -> Bool {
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

public struct EmberSparkPreferencesErrorBannerView: View {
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

public struct EmberSparkPreferencesCardView: View {
    @ObservedObject private var controller: EmberSparkPreferencesController

    public init(controller: EmberSparkPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Ember Sparks")
                .font(.headline)

            if let error = controller.error {
                EmberSparkPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Enable Ember Sparks",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Spark Palette",
                selection: Binding(
                    get: { controller.snapshot.palette },
                    set: { controller.setPalette($0) }
                )
            ) {
                ForEach(EmberSparkPalette.allCases) { palette in
                    Text(palette.displayName).tag(palette)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.particleCount },
                    set: { controller.setParticleCount($0) }
                ),
                in: EmberSparkBounds.minParticleCount...EmberSparkBounds.maxParticleCount,
                step: 2
            ) {
                Text("Particle Count: \(controller.snapshot.particleCount)")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.driftHeightPoints },
                    set: { controller.setDriftHeightPoints($0) }
                ),
                in: EmberSparkBounds.minDriftHeightPoints...EmberSparkBounds.maxDriftHeightPoints,
                step: 4
            ) {
                Text("Drift Height: \(controller.snapshot.driftHeightPoints) pt")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Combo Merges Only",
                isOn: Binding(
                    get: { controller.snapshot.comboOnly },
                    set: { controller.setComboOnly($0) }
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
