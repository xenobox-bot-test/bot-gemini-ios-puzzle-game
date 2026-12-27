import Foundation

public enum GabbroBackdropStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case dimmed
    case blurred
    case solid

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .dimmed:
            return "Dimmed"
        case .blurred:
            return "Blurred"
        case .solid:
            return "Solid"
        }
    }

    public var minimumDimOpacity: Double {
        switch self {
        case .dimmed:
            return 0.45
        case .blurred:
            return 0.65
        case .solid:
            return 0.95
        }
    }
}

public enum GabbroPauseSheetBounds {
    public static let minSheetCornerRadiusPoints: Double = 8.0
    public static let maxSheetCornerRadiusPoints: Double = 32.0
    public static let defaultSheetCornerRadiusPoints: Double = 20.0

    public static let minDimStrength: Double = 0.1
    public static let maxDimStrength: Double = 0.95
    public static let defaultDimStrength: Double = 0.55

    public static let minSheetWidthPoints: Double = 240.0
    public static let maxSheetWidthPoints: Double = 480.0

    public static let defaultBackdropStyle: GabbroBackdropStyle = .blurred
    public static let defaultShowLevelStatsEnabled: Bool = true

    public static func isValidSheetCornerRadiusPoints(_ value: Double) -> Bool {
        value.isFinite && value >= minSheetCornerRadiusPoints && value <= maxSheetCornerRadiusPoints
    }

    public static func clampSheetCornerRadiusPoints(_ value: Double) -> Double {
        guard value.isFinite else { return defaultSheetCornerRadiusPoints }
        let clamped = min(max(value, minSheetCornerRadiusPoints), maxSheetCornerRadiusPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidDimStrength(_ value: Double) -> Bool {
        value.isFinite && value >= minDimStrength && value <= maxDimStrength
    }

    public static func clampDimStrength(_ value: Double) -> Double {
        guard value.isFinite else { return defaultDimStrength }
        let clamped = min(max(value, minDimStrength), maxDimStrength)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct GabbroPauseSheetPreferencesSnapshot: Codable, Equatable, Sendable {
    public var backdropStyle: GabbroBackdropStyle
    public var sheetCornerRadiusPoints: Double
    public var dimStrength: Double
    public var showLevelStatsEnabled: Bool

    public static let `default` = GabbroPauseSheetPreferencesSnapshot(
        backdropStyle: GabbroPauseSheetBounds.defaultBackdropStyle,
        sheetCornerRadiusPoints: GabbroPauseSheetBounds.defaultSheetCornerRadiusPoints,
        dimStrength: GabbroPauseSheetBounds.defaultDimStrength,
        showLevelStatsEnabled: GabbroPauseSheetBounds.defaultShowLevelStatsEnabled
    )

    public init(
        backdropStyle: GabbroBackdropStyle = GabbroPauseSheetBounds.defaultBackdropStyle,
        sheetCornerRadiusPoints: Double = GabbroPauseSheetBounds.defaultSheetCornerRadiusPoints,
        dimStrength: Double = GabbroPauseSheetBounds.defaultDimStrength,
        showLevelStatsEnabled: Bool = GabbroPauseSheetBounds.defaultShowLevelStatsEnabled
    ) {
        self.backdropStyle = backdropStyle
        self.sheetCornerRadiusPoints = GabbroPauseSheetBounds.clampSheetCornerRadiusPoints(sheetCornerRadiusPoints)
        self.dimStrength = GabbroPauseSheetBounds.clampDimStrength(dimStrength)
        self.showLevelStatsEnabled = showLevelStatsEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case backdropStyle
        case sheetCornerRadiusPoints
        case dimStrength
        case showLevelStatsEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedStyle = try container.decode(GabbroBackdropStyle.self, forKey: .backdropStyle)
        let decodedRadius = try container.decode(Double.self, forKey: .sheetCornerRadiusPoints)
        let decodedDim = try container.decode(Double.self, forKey: .dimStrength)
        let decodedStats = try container.decode(Bool.self, forKey: .showLevelStatsEnabled)

        guard GabbroPauseSheetBounds.isValidSheetCornerRadiusPoints(decodedRadius) else {
            throw DecodingError.dataCorruptedError(
                forKey: .sheetCornerRadiusPoints,
                in: container,
                debugDescription: "sheetCornerRadiusPoints must be finite and within [8.0, 32.0]."
            )
        }
        guard GabbroPauseSheetBounds.isValidDimStrength(decodedDim) else {
            throw DecodingError.dataCorruptedError(
                forKey: .dimStrength,
                in: container,
                debugDescription: "dimStrength must be finite and within [0.1, 0.95]."
            )
        }

        self.backdropStyle = decodedStyle
        self.sheetCornerRadiusPoints = decodedRadius == 0.0 ? 0.0 : decodedRadius
        self.dimStrength = decodedDim == 0.0 ? 0.0 : decodedDim
        self.showLevelStatsEnabled = decodedStats
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(backdropStyle, forKey: .backdropStyle)
        try container.encode(sheetCornerRadiusPoints == 0.0 ? 0.0 : sheetCornerRadiusPoints, forKey: .sheetCornerRadiusPoints)
        try container.encode(dimStrength == 0.0 ? 0.0 : dimStrength, forKey: .dimStrength)
        try container.encode(showLevelStatsEnabled, forKey: .showLevelStatsEnabled)
    }

    public func effectiveDimOpacity(reduceTransparencyActive: Bool) -> Double {
        let safeDim = GabbroPauseSheetBounds.clampDimStrength(dimStrength)
        let base = max(safeDim, backdropStyle.minimumDimOpacity)
        let adjusted = reduceTransparencyActive ? 0.95 : base
        let clamped = min(max(adjusted, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func effectiveSheetWidthPoints(viewportWidth: Double) -> Double {
        let safeWidth: Double
        if viewportWidth == .infinity {
            return GabbroPauseSheetBounds.maxSheetWidthPoints
        } else if viewportWidth == -.infinity {
            return GabbroPauseSheetBounds.minSheetWidthPoints
        } else if viewportWidth.isFinite {
            safeWidth = max(viewportWidth * 0.85, GabbroPauseSheetBounds.minSheetWidthPoints)
        } else {
            return GabbroPauseSheetBounds.minSheetWidthPoints
        }
        let clamped = min(max(safeWidth, GabbroPauseSheetBounds.minSheetWidthPoints), GabbroPauseSheetBounds.maxSheetWidthPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum GabbroPauseSheetPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved pause sheet preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save pause sheet preferences: \(reason)"
        }
    }
}

public protocol GabbroPauseSheetPreferencesStore: Sendable {
    func load() -> Result<GabbroPauseSheetPreferencesSnapshot, GabbroPauseSheetPreferencesError>
    func save(_ snapshot: GabbroPauseSheetPreferencesSnapshot) -> Result<Void, GabbroPauseSheetPreferencesError>
    func clear() -> Result<Void, GabbroPauseSheetPreferencesError>
}

public final class UserDefaultsGabbroPauseSheetPreferencesStore: GabbroPauseSheetPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.gabbroPauseSheetPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsGabbroPauseSheetPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<GabbroPauseSheetPreferencesSnapshot, GabbroPauseSheetPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(GabbroPauseSheetPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: GabbroPauseSheetPreferencesSnapshot) -> Result<Void, GabbroPauseSheetPreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, GabbroPauseSheetPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryGabbroPauseSheetPreferencesStore: GabbroPauseSheetPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: GabbroPauseSheetPreferencesSnapshot?
    private var forcedLoadError: GabbroPauseSheetPreferencesError?
    private var forcedSaveError: GabbroPauseSheetPreferencesError?

    public init(initialSnapshot: GabbroPauseSheetPreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: GabbroPauseSheetPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: GabbroPauseSheetPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<GabbroPauseSheetPreferencesSnapshot, GabbroPauseSheetPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: GabbroPauseSheetPreferencesSnapshot) -> Result<Void, GabbroPauseSheetPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, GabbroPauseSheetPreferencesError> {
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
public final class GabbroPauseSheetPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: GabbroPauseSheetPreferencesSnapshot
    @Published public private(set) var error: GabbroPauseSheetPreferencesError?

    private let store: GabbroPauseSheetPreferencesStore

    public init(store: GabbroPauseSheetPreferencesStore = UserDefaultsGabbroPauseSheetPreferencesStore()) {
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

    public func setBackdropStyle(_ style: GabbroBackdropStyle) {
        var next = snapshot
        next.backdropStyle = style
        persist(next)
    }

    public func setSheetCornerRadiusPoints(_ points: Double) {
        var next = snapshot
        next.sheetCornerRadiusPoints = GabbroPauseSheetBounds.clampSheetCornerRadiusPoints(points)
        persist(next)
    }

    public func setDimStrength(_ strength: Double) {
        var next = snapshot
        next.dimStrength = GabbroPauseSheetBounds.clampDimStrength(strength)
        persist(next)
    }

    public func setShowLevelStatsEnabled(_ enabled: Bool) {
        var next = snapshot
        next.showLevelStatsEnabled = enabled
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

    private func persist(_ next: GabbroPauseSheetPreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct GabbroPauseSheetErrorBannerView: View {
    public let error: GabbroPauseSheetPreferencesError
    public let onDismiss: () -> Void

    public init(error: GabbroPauseSheetPreferencesError, onDismiss: @escaping () -> Void) {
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

public struct GabbroPauseSheetPreferencesCardView: View {
    @ObservedObject public var controller: GabbroPauseSheetPreferencesController

    public init(controller: GabbroPauseSheetPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Pause Sheet")
                .font(.headline)

            if let error = controller.error {
                GabbroPauseSheetErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Backdrop",
                selection: Binding(
                    get: { controller.snapshot.backdropStyle },
                    set: { controller.setBackdropStyle($0) }
                )
            ) {
                ForEach(GabbroBackdropStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Corner radius: \(Int(controller.snapshot.sheetCornerRadiusPoints.rounded())) pt")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.sheetCornerRadiusPoints },
                        set: { controller.setSheetCornerRadiusPoints($0) }
                    ),
                    in: GabbroPauseSheetBounds.minSheetCornerRadiusPoints...GabbroPauseSheetBounds.maxSheetCornerRadiusPoints
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Dim strength: \(Int((controller.snapshot.dimStrength * 100.0).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.dimStrength },
                        set: { controller.setDimStrength($0) }
                    ),
                    in: GabbroPauseSheetBounds.minDimStrength...GabbroPauseSheetBounds.maxDimStrength
                )
            }

            Toggle(
                "Show level stats",
                isOn: Binding(
                    get: { controller.snapshot.showLevelStatsEnabled },
                    set: { controller.setShowLevelStatsEnabled($0) }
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
