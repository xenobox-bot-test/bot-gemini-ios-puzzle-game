import Foundation

public enum RhyoliteBannerStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case compact
    case standard
    case prominent

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .compact:
            return "Compact"
        case .standard:
            return "Standard"
        case .prominent:
            return "Prominent"
        }
    }

    public var heightScaleFactor: Double {
        switch self {
        case .compact:
            return 0.8
        case .standard:
            return 1.0
        case .prominent:
            return 1.25
        }
    }
}

public enum RhyoliteScoreBannerBounds {
    public static let minHeightPoints: Double = 36.0
    public static let maxHeightPoints: Double = 88.0
    public static let defaultHeightPoints: Double = 52.0

    public static let minBackgroundOpacity: Double = 0.0
    public static let maxBackgroundOpacity: Double = 1.0
    public static let defaultBackgroundOpacity: Double = 0.9

    public static let defaultBannerStyle: RhyoliteBannerStyle = .standard
    public static let defaultAnimateScoreTicksEnabled: Bool = true

    public static let minComboMultiplier: Double = 1.0
    public static let maxComboMultiplier: Double = 5.0

    public static func isValidHeightPoints(_ value: Double) -> Bool {
        value.isFinite && value >= minHeightPoints && value <= maxHeightPoints
    }

    public static func clampHeightPoints(_ value: Double) -> Double {
        guard value.isFinite else { return defaultHeightPoints }
        let clamped = min(max(value, minHeightPoints), maxHeightPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidBackgroundOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minBackgroundOpacity && value <= maxBackgroundOpacity
    }

    public static func clampBackgroundOpacity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultBackgroundOpacity }
        let clamped = min(max(value, minBackgroundOpacity), maxBackgroundOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct RhyoliteScoreBannerPreferencesSnapshot: Codable, Equatable, Sendable {
    public var bannerStyle: RhyoliteBannerStyle
    public var heightPoints: Double
    public var backgroundOpacity: Double
    public var animateScoreTicksEnabled: Bool

    public static let `default` = RhyoliteScoreBannerPreferencesSnapshot(
        bannerStyle: RhyoliteScoreBannerBounds.defaultBannerStyle,
        heightPoints: RhyoliteScoreBannerBounds.defaultHeightPoints,
        backgroundOpacity: RhyoliteScoreBannerBounds.defaultBackgroundOpacity,
        animateScoreTicksEnabled: RhyoliteScoreBannerBounds.defaultAnimateScoreTicksEnabled
    )

    public init(
        bannerStyle: RhyoliteBannerStyle = RhyoliteScoreBannerBounds.defaultBannerStyle,
        heightPoints: Double = RhyoliteScoreBannerBounds.defaultHeightPoints,
        backgroundOpacity: Double = RhyoliteScoreBannerBounds.defaultBackgroundOpacity,
        animateScoreTicksEnabled: Bool = RhyoliteScoreBannerBounds.defaultAnimateScoreTicksEnabled
    ) {
        self.bannerStyle = bannerStyle
        self.heightPoints = RhyoliteScoreBannerBounds.clampHeightPoints(heightPoints)
        self.backgroundOpacity = RhyoliteScoreBannerBounds.clampBackgroundOpacity(backgroundOpacity)
        self.animateScoreTicksEnabled = animateScoreTicksEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case bannerStyle
        case heightPoints
        case backgroundOpacity
        case animateScoreTicksEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedStyle = try container.decode(RhyoliteBannerStyle.self, forKey: .bannerStyle)
        let decodedHeight = try container.decode(Double.self, forKey: .heightPoints)
        let decodedOpacity = try container.decode(Double.self, forKey: .backgroundOpacity)
        let decodedAnimate = try container.decode(Bool.self, forKey: .animateScoreTicksEnabled)

        guard RhyoliteScoreBannerBounds.isValidHeightPoints(decodedHeight) else {
            throw DecodingError.dataCorruptedError(
                forKey: .heightPoints,
                in: container,
                debugDescription: "heightPoints must be finite and within [36.0, 88.0]."
            )
        }
        guard RhyoliteScoreBannerBounds.isValidBackgroundOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .backgroundOpacity,
                in: container,
                debugDescription: "backgroundOpacity must be finite and within [0.0, 1.0]."
            )
        }

        self.bannerStyle = decodedStyle
        self.heightPoints = decodedHeight == 0.0 ? 0.0 : decodedHeight
        self.backgroundOpacity = decodedOpacity == 0.0 ? 0.0 : decodedOpacity
        self.animateScoreTicksEnabled = decodedAnimate
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(bannerStyle, forKey: .bannerStyle)
        try container.encode(heightPoints == 0.0 ? 0.0 : heightPoints, forKey: .heightPoints)
        try container.encode(backgroundOpacity == 0.0 ? 0.0 : backgroundOpacity, forKey: .backgroundOpacity)
        try container.encode(animateScoreTicksEnabled, forKey: .animateScoreTicksEnabled)
    }

    public func effectiveHeightPoints() -> Double {
        let safeHeight = RhyoliteScoreBannerBounds.clampHeightPoints(heightPoints)
        let result = safeHeight * bannerStyle.heightScaleFactor
        guard result.isFinite else { return RhyoliteScoreBannerBounds.maxHeightPoints * bannerStyle.heightScaleFactor }
        return result == 0.0 ? 0.0 : result
    }

    public func effectiveBackgroundOpacity(comboMultiplier: Double) -> Double {
        let baseOpacity = RhyoliteScoreBannerBounds.clampBackgroundOpacity(backgroundOpacity)
        let clampedCombo: Double
        if comboMultiplier == .infinity {
            clampedCombo = RhyoliteScoreBannerBounds.maxComboMultiplier
        } else if comboMultiplier == -.infinity {
            clampedCombo = RhyoliteScoreBannerBounds.minComboMultiplier
        } else if comboMultiplier.isFinite {
            clampedCombo = min(max(comboMultiplier, RhyoliteScoreBannerBounds.minComboMultiplier), RhyoliteScoreBannerBounds.maxComboMultiplier)
        } else {
            return baseOpacity
        }
        let boost = (clampedCombo - RhyoliteScoreBannerBounds.minComboMultiplier) / (RhyoliteScoreBannerBounds.maxComboMultiplier - RhyoliteScoreBannerBounds.minComboMultiplier) * 0.15
        let adjusted = min(max(baseOpacity + boost, RhyoliteScoreBannerBounds.minBackgroundOpacity), RhyoliteScoreBannerBounds.maxBackgroundOpacity)
        return adjusted == 0.0 ? 0.0 : adjusted
    }
}

public enum RhyoliteScoreBannerPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved score banner preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save score banner preferences: \(reason)"
        }
    }
}

public protocol RhyoliteScoreBannerPreferencesStore: Sendable {
    func load() -> Result<RhyoliteScoreBannerPreferencesSnapshot, RhyoliteScoreBannerPreferencesError>
    func save(_ snapshot: RhyoliteScoreBannerPreferencesSnapshot) -> Result<Void, RhyoliteScoreBannerPreferencesError>
    func clear() -> Result<Void, RhyoliteScoreBannerPreferencesError>
}

public final class UserDefaultsRhyoliteScoreBannerPreferencesStore: RhyoliteScoreBannerPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.rhyoliteScoreBannerPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsRhyoliteScoreBannerPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<RhyoliteScoreBannerPreferencesSnapshot, RhyoliteScoreBannerPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(RhyoliteScoreBannerPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: RhyoliteScoreBannerPreferencesSnapshot) -> Result<Void, RhyoliteScoreBannerPreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, RhyoliteScoreBannerPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryRhyoliteScoreBannerPreferencesStore: RhyoliteScoreBannerPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: RhyoliteScoreBannerPreferencesSnapshot?
    private var forcedLoadError: RhyoliteScoreBannerPreferencesError?
    private var forcedSaveError: RhyoliteScoreBannerPreferencesError?

    public init(initialSnapshot: RhyoliteScoreBannerPreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: RhyoliteScoreBannerPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: RhyoliteScoreBannerPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<RhyoliteScoreBannerPreferencesSnapshot, RhyoliteScoreBannerPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: RhyoliteScoreBannerPreferencesSnapshot) -> Result<Void, RhyoliteScoreBannerPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, RhyoliteScoreBannerPreferencesError> {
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
public final class RhyoliteScoreBannerPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: RhyoliteScoreBannerPreferencesSnapshot
    @Published public private(set) var error: RhyoliteScoreBannerPreferencesError?

    private let store: RhyoliteScoreBannerPreferencesStore

    public init(store: RhyoliteScoreBannerPreferencesStore = UserDefaultsRhyoliteScoreBannerPreferencesStore()) {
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

    public func setBannerStyle(_ style: RhyoliteBannerStyle) {
        var next = snapshot
        next.bannerStyle = style
        persist(next)
    }

    public func setHeightPoints(_ points: Double) {
        var next = snapshot
        next.heightPoints = RhyoliteScoreBannerBounds.clampHeightPoints(points)
        persist(next)
    }

    public func setBackgroundOpacity(_ opacity: Double) {
        var next = snapshot
        next.backgroundOpacity = RhyoliteScoreBannerBounds.clampBackgroundOpacity(opacity)
        persist(next)
    }

    public func setAnimateScoreTicksEnabled(_ enabled: Bool) {
        var next = snapshot
        next.animateScoreTicksEnabled = enabled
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

    private func persist(_ next: RhyoliteScoreBannerPreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct RhyoliteScoreBannerErrorBannerView: View {
    public let error: RhyoliteScoreBannerPreferencesError
    public let onDismiss: () -> Void

    public init(error: RhyoliteScoreBannerPreferencesError, onDismiss: @escaping () -> Void) {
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

public struct RhyoliteScoreBannerPreferencesCardView: View {
    @ObservedObject public var controller: RhyoliteScoreBannerPreferencesController

    public init(controller: RhyoliteScoreBannerPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Score Banner")
                .font(.headline)

            if let error = controller.error {
                RhyoliteScoreBannerErrorBannerView(error: error) {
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
                ForEach(RhyoliteBannerStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Height: \(Int(controller.snapshot.heightPoints.rounded())) pt")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.heightPoints },
                        set: { controller.setHeightPoints($0) }
                    ),
                    in: RhyoliteScoreBannerBounds.minHeightPoints...RhyoliteScoreBannerBounds.maxHeightPoints
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Opacity: \(Int((controller.snapshot.backgroundOpacity * 100.0).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.backgroundOpacity },
                        set: { controller.setBackgroundOpacity($0) }
                    ),
                    in: RhyoliteScoreBannerBounds.minBackgroundOpacity...RhyoliteScoreBannerBounds.maxBackgroundOpacity
                )
            }

            Toggle(
                "Animate score ticks",
                isOn: Binding(
                    get: { controller.snapshot.animateScoreTicksEnabled },
                    set: { controller.setAnimateScoreTicksEnabled($0) }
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
