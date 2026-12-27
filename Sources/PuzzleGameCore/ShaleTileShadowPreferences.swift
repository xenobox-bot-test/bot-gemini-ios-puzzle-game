import Foundation

public enum ShaleShadowProfile: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case soft
    case grounded
    case elevated

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .soft:
            return "Soft"
        case .grounded:
            return "Grounded"
        case .elevated:
            return "Elevated"
        }
    }

    public var offsetMultiplier: Double {
        switch self {
        case .soft:
            return 0.80
        case .grounded:
            return 1.00
        case .elevated:
            return 1.35
        }
    }
}

public enum ShaleTileShadowBounds {
    public static let minBlurRadiusPoints: Double = 0.0
    public static let maxBlurRadiusPoints: Double = 24.0
    public static let defaultBlurRadiusPoints: Double = 8.0

    public static let minShadowOpacity: Double = 0.0
    public static let maxShadowOpacity: Double = 1.0
    public static let defaultShadowOpacity: Double = 0.35

    public static let defaultShadowProfile: ShaleShadowProfile = .grounded
    public static let defaultFlattenWhenDraggingEnabled: Bool = false

    public static let minLiftFactor: Double = 0.0
    public static let maxLiftFactor: Double = 2.0

    public static func isValidBlurRadiusPoints(_ value: Double) -> Bool {
        value.isFinite && value >= minBlurRadiusPoints && value <= maxBlurRadiusPoints
    }

    public static func clampBlurRadiusPoints(_ value: Double) -> Double {
        guard value.isFinite else { return defaultBlurRadiusPoints }
        let clamped = min(max(value, minBlurRadiusPoints), maxBlurRadiusPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidShadowOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minShadowOpacity && value <= maxShadowOpacity
    }

    public static func clampShadowOpacity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultShadowOpacity }
        let clamped = min(max(value, minShadowOpacity), maxShadowOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct ShaleTileShadowPreferencesSnapshot: Codable, Equatable, Sendable {
    public var shadowProfile: ShaleShadowProfile
    public var blurRadiusPoints: Double
    public var shadowOpacity: Double
    public var flattenWhenDraggingEnabled: Bool

    public static let `default` = ShaleTileShadowPreferencesSnapshot(
        shadowProfile: ShaleTileShadowBounds.defaultShadowProfile,
        blurRadiusPoints: ShaleTileShadowBounds.defaultBlurRadiusPoints,
        shadowOpacity: ShaleTileShadowBounds.defaultShadowOpacity,
        flattenWhenDraggingEnabled: ShaleTileShadowBounds.defaultFlattenWhenDraggingEnabled
    )

    public init(
        shadowProfile: ShaleShadowProfile = ShaleTileShadowBounds.defaultShadowProfile,
        blurRadiusPoints: Double = ShaleTileShadowBounds.defaultBlurRadiusPoints,
        shadowOpacity: Double = ShaleTileShadowBounds.defaultShadowOpacity,
        flattenWhenDraggingEnabled: Bool = ShaleTileShadowBounds.defaultFlattenWhenDraggingEnabled
    ) {
        self.shadowProfile = shadowProfile
        self.blurRadiusPoints = ShaleTileShadowBounds.clampBlurRadiusPoints(blurRadiusPoints)
        self.shadowOpacity = ShaleTileShadowBounds.clampShadowOpacity(shadowOpacity)
        self.flattenWhenDraggingEnabled = flattenWhenDraggingEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case shadowProfile
        case blurRadiusPoints
        case shadowOpacity
        case flattenWhenDraggingEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedProfile = try container.decode(ShaleShadowProfile.self, forKey: .shadowProfile)
        let decodedBlur = try container.decode(Double.self, forKey: .blurRadiusPoints)
        let decodedOpacity = try container.decode(Double.self, forKey: .shadowOpacity)
        let decodedFlatten = try container.decode(Bool.self, forKey: .flattenWhenDraggingEnabled)

        guard ShaleTileShadowBounds.isValidBlurRadiusPoints(decodedBlur) else {
            throw DecodingError.dataCorruptedError(
                forKey: .blurRadiusPoints,
                in: container,
                debugDescription: "blurRadiusPoints must be finite and within [0.0, 24.0]."
            )
        }
        guard ShaleTileShadowBounds.isValidShadowOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .shadowOpacity,
                in: container,
                debugDescription: "shadowOpacity must be finite and within [0.0, 1.0]."
            )
        }

        self.shadowProfile = decodedProfile
        self.blurRadiusPoints = decodedBlur == 0.0 ? 0.0 : decodedBlur
        self.shadowOpacity = decodedOpacity == 0.0 ? 0.0 : decodedOpacity
        self.flattenWhenDraggingEnabled = decodedFlatten
    }

    public func validated() -> ShaleTileShadowPreferencesSnapshot {
        ShaleTileShadowPreferencesSnapshot(
            shadowProfile: shadowProfile,
            blurRadiusPoints: blurRadiusPoints,
            shadowOpacity: shadowOpacity,
            flattenWhenDraggingEnabled: flattenWhenDraggingEnabled
        )
    }

    public func effectiveBlurRadius(liftFactor: Double, isDragging: Bool) -> Double {
        if flattenWhenDraggingEnabled && isDragging {
            return 0.0
        }
        guard blurRadiusPoints.isFinite, blurRadiusPoints > 0.0 else { return 0.0 }
        let safeLift: Double
        if liftFactor == .infinity {
            safeLift = ShaleTileShadowBounds.maxLiftFactor
        } else if liftFactor == -.infinity {
            safeLift = ShaleTileShadowBounds.minLiftFactor
        } else if liftFactor.isFinite {
            safeLift = min(max(liftFactor, ShaleTileShadowBounds.minLiftFactor), ShaleTileShadowBounds.maxLiftFactor)
        } else {
            safeLift = 1.0
        }
        let raw = blurRadiusPoints * shadowProfile.offsetMultiplier * (0.5 + safeLift * 0.5)
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        return raw == 0.0 ? 0.0 : raw
    }

    public func effectiveShadowOpacity(isDarkMode: Bool, isDragging: Bool) -> Double {
        if flattenWhenDraggingEnabled && isDragging {
            return 0.0
        }
        guard shadowOpacity.isFinite, shadowOpacity > 0.0 else { return 0.0 }
        let modeMultiplier = isDarkMode ? 1.2 : 1.0
        let raw = shadowOpacity * modeMultiplier
        guard raw.isFinite else { return 0.0 }
        let clamped = min(max(raw, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum ShaleTileShadowPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol ShaleTileShadowPreferencesStore: Sendable {
    func load() -> Result<ShaleTileShadowPreferencesSnapshot, ShaleTileShadowPreferencesError>
    func save(_ snapshot: ShaleTileShadowPreferencesSnapshot) -> Result<Void, ShaleTileShadowPreferencesError>
    func clear() -> Result<Void, ShaleTileShadowPreferencesError>
}

public final class InMemoryShaleTileShadowPreferencesStore: ShaleTileShadowPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: ShaleTileShadowPreferencesSnapshot
    private var forcedSaveError: ShaleTileShadowPreferencesError?
    private var forcedLoadError: ShaleTileShadowPreferencesError?

    public init(initial: ShaleTileShadowPreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: ShaleTileShadowPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: ShaleTileShadowPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<ShaleTileShadowPreferencesSnapshot, ShaleTileShadowPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: ShaleTileShadowPreferencesSnapshot) -> Result<Void, ShaleTileShadowPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, ShaleTileShadowPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsShaleTileShadowPreferencesStore: ShaleTileShadowPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.shaleTileShadowPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsShaleTileShadowPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<ShaleTileShadowPreferencesSnapshot, ShaleTileShadowPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(ShaleTileShadowPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: ShaleTileShadowPreferencesSnapshot) -> Result<Void, ShaleTileShadowPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, ShaleTileShadowPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class ShaleTileShadowPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: ShaleTileShadowPreferencesSnapshot
    @Published public private(set) var error: ShaleTileShadowPreferencesError?

    private let store: any ShaleTileShadowPreferencesStore

    public init(store: any ShaleTileShadowPreferencesStore = UserDefaultsShaleTileShadowPreferencesStore()) {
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

    public func setShadowProfile(_ profile: ShaleShadowProfile) {
        var next = snapshot
        next.shadowProfile = profile
        apply(next)
    }

    public func setBlurRadiusPoints(_ radius: Double) {
        var next = snapshot
        next.blurRadiusPoints = ShaleTileShadowBounds.clampBlurRadiusPoints(radius)
        apply(next)
    }

    public func setShadowOpacity(_ opacity: Double) {
        var next = snapshot
        next.shadowOpacity = ShaleTileShadowBounds.clampShadowOpacity(opacity)
        apply(next)
    }

    public func setFlattenWhenDraggingEnabled(_ enabled: Bool) {
        var next = snapshot
        next.flattenWhenDraggingEnabled = enabled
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

    private func apply(_ candidate: ShaleTileShadowPreferencesSnapshot) {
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

public struct ShaleTileShadowErrorBannerView: View {
    public let error: ShaleTileShadowPreferencesError
    public let onDismiss: () -> Void

    public init(error: ShaleTileShadowPreferencesError, onDismiss: @escaping () -> Void) {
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
            return "Saved shale tile shadow settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save shale tile shadow settings: \(reason)"
        }
    }
}

public struct ShaleTileShadowCardView: View {
    @ObservedObject public var controller: ShaleTileShadowPreferencesController

    public init(controller: ShaleTileShadowPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Shale Tile Shadow")
                .font(.headline)

            if let error = controller.error {
                ShaleTileShadowErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Shadow Profile",
                selection: Binding(
                    get: { controller.snapshot.shadowProfile },
                    set: { controller.setShadowProfile($0) }
                )
            ) {
                ForEach(ShaleShadowProfile.allCases) { profile in
                    Text(profile.displayName).tag(profile)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Blur Radius: \(String(format: "%.1fpt", controller.snapshot.blurRadiusPoints))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.blurRadiusPoints },
                        set: { controller.setBlurRadiusPoints($0) }
                    ),
                    in: ShaleTileShadowBounds.minBlurRadiusPoints...ShaleTileShadowBounds.maxBlurRadiusPoints
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Shadow Opacity: \(Int((controller.snapshot.shadowOpacity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.shadowOpacity },
                        set: { controller.setShadowOpacity($0) }
                    ),
                    in: ShaleTileShadowBounds.minShadowOpacity...ShaleTileShadowBounds.maxShadowOpacity
                )
            }

            Toggle(
                "Flatten While Dragging",
                isOn: Binding(
                    get: { controller.snapshot.flattenWhenDraggingEnabled },
                    set: { controller.setFlattenWhenDraggingEnabled($0) }
                )
            )

            Button("Reset Shadow Defaults") {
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
