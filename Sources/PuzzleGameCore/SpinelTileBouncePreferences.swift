import Foundation

public enum SpinelBounceStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case gentle
    case springy
    case crisp

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .gentle:
            return "Gentle"
        case .springy:
            return "Springy"
        case .crisp:
            return "Crisp"
        }
    }

    public var heightMultiplier: Double {
        switch self {
        case .gentle:
            return 0.75
        case .springy:
            return 1.2
        case .crisp:
            return 0.9
        }
    }
}

public enum SpinelTileBounceBounds {
    public static let minBounceHeight: Double = 0.0
    public static let maxBounceHeight: Double = 16.0
    public static let defaultBounceHeight: Double = 6.0
    public static let maxEffectiveHeight: Double = 20.0

    public static let minDampingFactor: Double = 0.3
    public static let maxDampingFactor: Double = 0.95
    public static let defaultDampingFactor: Double = 0.7

    public static let minDropSpeed: Double = 0.0
    public static let maxDropSpeed: Double = 3.0

    public static let defaultBounceStyle: SpinelBounceStyle = .springy
    public static let defaultDisableOnReduceMotionEnabled: Bool = true

    public static func isValidBounceHeight(_ value: Double) -> Bool {
        value.isFinite && value >= minBounceHeight && value <= maxBounceHeight
    }

    public static func clampBounceHeight(_ value: Double) -> Double {
        guard value.isFinite else { return defaultBounceHeight }
        let clamped = min(max(value, minBounceHeight), maxBounceHeight)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidDampingFactor(_ value: Double) -> Bool {
        value.isFinite && value >= minDampingFactor && value <= maxDampingFactor
    }

    public static func clampDampingFactor(_ value: Double) -> Double {
        guard value.isFinite else { return defaultDampingFactor }
        let clamped = min(max(value, minDampingFactor), maxDampingFactor)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct SpinelTileBouncePreferencesSnapshot: Codable, Equatable, Sendable {
    public var bounceStyle: SpinelBounceStyle
    public var bounceHeight: Double
    public var dampingFactor: Double
    public var disableOnReduceMotionEnabled: Bool

    public static let `default` = SpinelTileBouncePreferencesSnapshot(
        bounceStyle: SpinelTileBounceBounds.defaultBounceStyle,
        bounceHeight: SpinelTileBounceBounds.defaultBounceHeight,
        dampingFactor: SpinelTileBounceBounds.defaultDampingFactor,
        disableOnReduceMotionEnabled: SpinelTileBounceBounds.defaultDisableOnReduceMotionEnabled
    )

    public init(
        bounceStyle: SpinelBounceStyle = SpinelTileBounceBounds.defaultBounceStyle,
        bounceHeight: Double = SpinelTileBounceBounds.defaultBounceHeight,
        dampingFactor: Double = SpinelTileBounceBounds.defaultDampingFactor,
        disableOnReduceMotionEnabled: Bool = SpinelTileBounceBounds.defaultDisableOnReduceMotionEnabled
    ) {
        self.bounceStyle = bounceStyle
        self.bounceHeight = SpinelTileBounceBounds.clampBounceHeight(bounceHeight)
        self.dampingFactor = SpinelTileBounceBounds.clampDampingFactor(dampingFactor)
        self.disableOnReduceMotionEnabled = disableOnReduceMotionEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case bounceStyle
        case bounceHeight
        case dampingFactor
        case disableOnReduceMotionEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedStyle = try container.decode(SpinelBounceStyle.self, forKey: .bounceStyle)
        let decodedHeight = try container.decode(Double.self, forKey: .bounceHeight)
        let decodedDamping = try container.decode(Double.self, forKey: .dampingFactor)
        let decodedDisable = try container.decode(Bool.self, forKey: .disableOnReduceMotionEnabled)

        guard SpinelTileBounceBounds.isValidBounceHeight(decodedHeight) else {
            throw DecodingError.dataCorruptedError(
                forKey: .bounceHeight,
                in: container,
                debugDescription: "bounceHeight must be finite and within [0.0, 16.0]."
            )
        }
        guard SpinelTileBounceBounds.isValidDampingFactor(decodedDamping) else {
            throw DecodingError.dataCorruptedError(
                forKey: .dampingFactor,
                in: container,
                debugDescription: "dampingFactor must be finite and within [0.3, 0.95]."
            )
        }

        self.bounceStyle = decodedStyle
        self.bounceHeight = decodedHeight == 0.0 ? 0.0 : decodedHeight
        self.dampingFactor = decodedDamping == 0.0 ? 0.0 : decodedDamping
        self.disableOnReduceMotionEnabled = decodedDisable
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(bounceStyle, forKey: .bounceStyle)
        try container.encode(bounceHeight == 0.0 ? 0.0 : bounceHeight, forKey: .bounceHeight)
        try container.encode(dampingFactor == 0.0 ? 0.0 : dampingFactor, forKey: .dampingFactor)
        try container.encode(disableOnReduceMotionEnabled, forKey: .disableOnReduceMotionEnabled)
    }

    public func effectiveBounceHeight(dropSpeed: Double, isReduceMotionActive: Bool) -> Double {
        if disableOnReduceMotionEnabled && isReduceMotionActive {
            return 0.0
        }
        let baseHeight = SpinelTileBounceBounds.clampBounceHeight(bounceHeight)
        let safeSpeed: Double
        if dropSpeed == .infinity {
            safeSpeed = SpinelTileBounceBounds.maxDropSpeed
        } else if dropSpeed == -.infinity {
            safeSpeed = SpinelTileBounceBounds.minDropSpeed
        } else if dropSpeed.isFinite {
            safeSpeed = min(max(dropSpeed, SpinelTileBounceBounds.minDropSpeed), SpinelTileBounceBounds.maxDropSpeed)
        } else {
            safeSpeed = 0.0
        }
        let damping = SpinelTileBounceBounds.clampDampingFactor(dampingFactor)
        let raw = baseHeight * bounceStyle.heightMultiplier * (0.5 + safeSpeed * 0.2) * (1.2 - damping * 0.4)
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(raw, SpinelTileBounceBounds.maxEffectiveHeight)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func shouldAnimateBounce(isReduceMotionActive: Bool) -> Bool {
        if disableOnReduceMotionEnabled && isReduceMotionActive {
            return false
        }
        return SpinelTileBounceBounds.clampBounceHeight(bounceHeight) > 0.0
    }
}

public enum SpinelTileBouncePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved tile bounce preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save tile bounce preferences: \(reason)"
        }
    }
}

public protocol SpinelTileBouncePreferencesStore: Sendable {
    func load() -> Result<SpinelTileBouncePreferencesSnapshot, SpinelTileBouncePreferencesError>
    func save(_ snapshot: SpinelTileBouncePreferencesSnapshot) -> Result<Void, SpinelTileBouncePreferencesError>
    func clear() -> Result<Void, SpinelTileBouncePreferencesError>
}

public final class UserDefaultsSpinelTileBouncePreferencesStore: SpinelTileBouncePreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.spinelTileBouncePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsSpinelTileBouncePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<SpinelTileBouncePreferencesSnapshot, SpinelTileBouncePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(SpinelTileBouncePreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: SpinelTileBouncePreferencesSnapshot) -> Result<Void, SpinelTileBouncePreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, SpinelTileBouncePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemorySpinelTileBouncePreferencesStore: SpinelTileBouncePreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: SpinelTileBouncePreferencesSnapshot?
    private var forcedLoadError: SpinelTileBouncePreferencesError?
    private var forcedSaveError: SpinelTileBouncePreferencesError?

    public init(initialSnapshot: SpinelTileBouncePreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: SpinelTileBouncePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: SpinelTileBouncePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<SpinelTileBouncePreferencesSnapshot, SpinelTileBouncePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: SpinelTileBouncePreferencesSnapshot) -> Result<Void, SpinelTileBouncePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, SpinelTileBouncePreferencesError> {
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
public final class SpinelTileBouncePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: SpinelTileBouncePreferencesSnapshot
    @Published public private(set) var error: SpinelTileBouncePreferencesError?

    private let store: SpinelTileBouncePreferencesStore

    public init(store: SpinelTileBouncePreferencesStore = UserDefaultsSpinelTileBouncePreferencesStore()) {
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

    public func setBounceStyle(_ style: SpinelBounceStyle) {
        var next = snapshot
        next.bounceStyle = style
        persist(next)
    }

    public func setBounceHeight(_ height: Double) {
        var next = snapshot
        next.bounceHeight = SpinelTileBounceBounds.clampBounceHeight(height)
        persist(next)
    }

    public func setDampingFactor(_ damping: Double) {
        var next = snapshot
        next.dampingFactor = SpinelTileBounceBounds.clampDampingFactor(damping)
        persist(next)
    }

    public func setDisableOnReduceMotionEnabled(_ enabled: Bool) {
        var next = snapshot
        next.disableOnReduceMotionEnabled = enabled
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

    private func persist(_ next: SpinelTileBouncePreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct SpinelTileBounceErrorBannerView: View {
    public let error: SpinelTileBouncePreferencesError
    public let onDismiss: () -> Void

    public init(error: SpinelTileBouncePreferencesError, onDismiss: @escaping () -> Void) {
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

public struct SpinelTileBouncePreferencesCardView: View {
    @ObservedObject public var controller: SpinelTileBouncePreferencesController

    public init(controller: SpinelTileBouncePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tile Bounce")
                .font(.headline)

            if let error = controller.error {
                SpinelTileBounceErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Style",
                selection: Binding(
                    get: { controller.snapshot.bounceStyle },
                    set: { controller.setBounceStyle($0) }
                )
            ) {
                ForEach(SpinelBounceStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Height: %.1fpt", controller.snapshot.bounceHeight))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.bounceHeight },
                        set: { controller.setBounceHeight($0) }
                    ),
                    in: SpinelTileBounceBounds.minBounceHeight...SpinelTileBounceBounds.maxBounceHeight
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Damping: %.2f", controller.snapshot.dampingFactor))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.dampingFactor },
                        set: { controller.setDampingFactor($0) }
                    ),
                    in: SpinelTileBounceBounds.minDampingFactor...SpinelTileBounceBounds.maxDampingFactor
                )
            }

            Toggle(
                "Disable on Reduce Motion",
                isOn: Binding(
                    get: { controller.snapshot.disableOnReduceMotionEnabled },
                    set: { controller.setDisableOnReduceMotionEnabled($0) }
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
